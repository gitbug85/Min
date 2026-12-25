use std::collections::HashMap;
use std::{env, fs, process};

use inkwell::builder::Builder;
use inkwell::attributes::{Attribute, AttributeLoc};
use inkwell::context::Context;
use inkwell::module::Module;
use inkwell::types::{BasicMetadataTypeEnum, BasicType, BasicTypeEnum};
use inkwell::values::{BasicMetadataValueEnum, BasicValueEnum, FunctionValue, IntValue, PointerValue};
use inkwell::{AddressSpace, FloatPredicate, IntPredicate};
use serde::Deserialize;

mod std_lib;
use std_lib::{StdFn, Ty};

// The AST as written by the Nim side (see toJson in src/ast/ast.nim)
#[derive(Deserialize, Debug)]
#[serde(tag = "kind")]
enum Node {
    #[serde(rename = "ASSIGNMENT")]
    Assignment {
        identifier: String,
        mutable: bool,
        #[allow(dead_code)]
        castable: bool,
        value: Box<Node>,
    },
    #[serde(rename = "IDENTIFIER")]
    Identifier { identifier: String },
    #[serde(rename = "STRING")]
    Str {
        literal: String,
        #[allow(dead_code)]
        dynamic: bool,
    },
    #[serde(rename = "INTEGER")]
    Integer { literal: i64, bits: String },
    #[serde(rename = "FLOAT")]
    Float {
        literal: f64,
        #[allow(dead_code)]
        bits: String,
    },
    #[serde(rename = "FN_CALL")]
    FnCall { identifier: String, arguments: Vec<Node> },
    #[serde(rename = "IF")]
    If { condition: Box<Node>, body: Vec<Node> },
    #[serde(rename = "BINARY_OPERATION")]
    BinaryOperation {
        operator: String,
        #[serde(rename = "lOperand")]
        l_operand: Box<Node>,
        #[serde(rename = "rOperand")]
        r_operand: Box<Node>,
    },
    #[serde(rename = "PARAMETER")]
    Parameter {
        #[allow(dead_code)]
        identifier: String,
        #[allow(dead_code)]
        ty: String,
    },
    #[serde(rename = "PROCEDURE")]
    Procedure {
        identifier: String,
        #[allow(dead_code)]
        parameters: Vec<Node>,
        #[serde(rename = "returnTy")]
        #[allow(dead_code)]
        return_ty: String,
        #[allow(dead_code)]
        body: Vec<Node>,
    },
    #[serde(rename = "USE")]
    Use { path: String },
    #[serde(rename = "UNARY_OPERATION")]
    UnaryOperation { operator: String, operand: Box<Node> },
}

type Res<T> = Result<T, String>;

struct Var<'ctx> {
    ptr: PointerValue<'ctx>,
    ty: BasicTypeEnum<'ctx>,
    mutable: bool,
}

struct Codegen<'ctx> {
    context: &'ctx Context,
    module: Module<'ctx>,
    builder: Builder<'ctx>,
    function: FunctionValue<'ctx>,
    vars: HashMap<String, Var<'ctx>>,
    imported: HashMap<&'static str, StdFn>, // functions brought in by use
    blocks: usize,
}

impl<'ctx> Codegen<'ctx> {
    fn new(context: &'ctx Context, name: &str) -> Self {
        let module = context.create_module(name);
        let builder = context.create_builder();

        // Every program is the body of main: i32 main()
        let main_ty = context.i32_type().fn_type(&[], false);
        let function = module.add_function("main", main_ty, None);
        let entry = context.append_basic_block(function, "entry");
        builder.position_at_end(entry);

        Codegen { context, module, builder, function, vars: HashMap::new(), imported: HashMap::new(), blocks: 0 }
    }

    fn ptr_type(&self) -> inkwell::types::PointerType<'ctx> {
        self.context.ptr_type(AddressSpace::default())
    }

    fn new_block(&mut self, name: &str) -> inkwell::basic_block::BasicBlock<'ctx> {
        self.blocks += 1;
        self.context.append_basic_block(self.function, &format!("{}{}", name, self.blocks))
    }

    // C library functions, declared on first use
    fn libc(&self, name: &str, params: &[BasicMetadataTypeEnum<'ctx>], variadic: bool) -> FunctionValue<'ctx> {
        if let Some(f) = self.module.get_function(name) {
            return f;
        }
        let ty = self.context.i32_type().fn_type(params, variadic);
        self.module.add_function(name, ty, None)
    }

    fn finish(self) -> Res<Module<'ctx>> {
        self.builder
            .build_return(Some(&self.context.i32_type().const_zero()))
            .map_err(|e| e.to_string())?;
        self.module.verify().map_err(|e| format!("Invalid LLVM module: {}", e.to_string()))?;
        Ok(self.module)
    }

    fn statements(&mut self, nodes: &[Node]) -> Res<()> {
        for node in nodes {
            self.statement(node)?;
        }
        Ok(())
    }

    fn statement(&mut self, node: &Node) -> Res<()> {
        match node {
            Node::Assignment { identifier, mutable, value, .. } => self.assignment(identifier, *mutable, value),
            Node::Use { path } => self.use_module(path),
            Node::Procedure { identifier, .. } => {
                Err(format!("Procedures are not supported by codegen yet ('{}')", identifier))
            }
            Node::FnCall { identifier, arguments } => self.fn_call(identifier, arguments),
            Node::If { condition, body } => self.if_statement(condition, body),
            _ => Err("Expression is not a statement".to_string()),
        }
    }

    fn assignment(&mut self, identifier: &str, mutable: bool, value: &Node) -> Res<()> {
        let val = self.expression(value)?;

        if let Some(var) = self.vars.get(identifier) {
            if !var.mutable {
                return Err(format!("Cannot reassign immutable variable '{}'", identifier));
            }
            if var.ty != val.get_type() {
                return Err(format!("Type mismatch assigning to '{}'", identifier));
            }
            self.builder.build_store(var.ptr, val).map_err(|e| e.to_string())?;
            return Ok(());
        }

        let ptr = self.builder.build_alloca(val.get_type(), identifier).map_err(|e| e.to_string())?;
        self.builder.build_store(ptr, val).map_err(|e| e.to_string())?;
        self.vars.insert(identifier.to_string(), Var { ptr, ty: val.get_type(), mutable });
        Ok(())
    }

    fn if_statement(&mut self, condition: &Node, body: &[Node]) -> Res<()> {
        let cond = self.expression(condition)?;
        let cond = self.to_bool(cond)?;

        let then_block = self.new_block("then");
        let end_block = self.new_block("end");
        self.builder
            .build_conditional_branch(cond, then_block, end_block)
            .map_err(|e| e.to_string())?;

        self.builder.position_at_end(then_block);
        self.statements(body)?;
        self.builder.build_unconditional_branch(end_block).map_err(|e| e.to_string())?;

        self.builder.position_at_end(end_block);
        Ok(())
    }

    fn use_module(&mut self, path: &str) -> Res<()> {
        let functions = std_lib::module(path).ok_or(format!("Unknown module '{}'", path))?;
        for func in functions {
            self.imported.insert(func.name, *func);
        }
        Ok(())
    }

    fn llvm_type(&self, ty: Ty) -> BasicTypeEnum<'ctx> {
        match ty {
            Ty::Str => self.ptr_type().into(),
            Ty::I8 => self.context.i8_type().into(),
            Ty::I16 => self.context.i16_type().into(),
            Ty::U8 => self.context.i8_type().into(),
            Ty::U16 => self.context.i16_type().into(),
            Ty::I32 => self.context.i32_type().into(),
            Ty::I64 => self.context.i64_type().into(),
            Ty::Bool => self.context.i8_type().into(), // Rust bool is a byte in the C abi
            Ty::Void => unreachable!("void has no value type"),
        }
    }

    // Calls a function from the Rust standard library, None for void functions
    fn std_call(&mut self, func: StdFn, arguments: &[Node]) -> Res<Option<BasicValueEnum<'ctx>>> {
        if arguments.len() != func.params.len() {
            return Err(format!("'{}' takes {} argument(s), got {}", func.name, func.params.len(), arguments.len()));
        }

        let mut args: Vec<BasicMetadataValueEnum<'ctx>> = vec![];
        for (argument, param) in arguments.iter().zip(func.params) {
            let val = self.expression(argument)?;
            let mismatch = || format!("Wrong argument type for '{}'", func.name);
            let val: BasicValueEnum<'ctx> = match (param, val) {
                (Ty::Str, BasicValueEnum::PointerValue(_)) => val,
                (Ty::I8 | Ty::I16 | Ty::U8 | Ty::U16 | Ty::I32 | Ty::I64 | Ty::Bool, BasicValueEnum::IntValue(int)) => {
                    let target = self.llvm_type(*param).into_int_type();
                    // Booleans (i1) are zero extended, other integers keep their sign
                    let signed = int.get_type().get_bit_width() != 1;
                    self.builder.build_int_cast_sign_flag(int, target, signed, "arg").map_err(|e| e.to_string())?.into()
                }
                _ => return Err(mismatch()),
            };
            args.push(val.into());
        }

        let param_types: Vec<BasicMetadataTypeEnum<'ctx>> = func.params.iter().map(|p| self.llvm_type(*p).into()).collect();
        let function = match self.module.get_function(func.symbol) {
            Some(existing) => existing,
            None => {
                let fn_type = match func.ret {
                    Ty::Void => self.context.void_type().fn_type(&param_types, false),
                    ret => self.llvm_type(ret).fn_type(&param_types, false),
                };
                self.module.add_function(func.symbol, fn_type, None)
            }
        };

        // The C abi extends 8 and 16 bit arguments to 32 bits, and the callee relies on it
        let call = self.builder.build_call(function, &args, "").map_err(|e| e.to_string())?;
        for (i, param) in func.params.iter().enumerate() {
            let extension = match param {
                Ty::I8 | Ty::I16 => "signext",
                Ty::U8 | Ty::U16 | Ty::Bool => "zeroext",
                _ => continue,
            };
            let kind = Attribute::get_named_enum_kind_id(extension);
            let attribute = self.context.create_enum_attribute(kind, 0);
            function.add_attribute(AttributeLoc::Param(i as u32), attribute);
            call.add_attribute(AttributeLoc::Param(i as u32), attribute);
        }
        if func.ret == Ty::Void {
            return Ok(None);
        }
        let result = call.try_as_basic_value().basic().ok_or("Function returned no value")?;

        if func.ret == Ty::Bool {
            let byte = result.into_int_value();
            let truth = self
                .builder
                .build_int_compare(IntPredicate::NE, byte, byte.get_type().const_zero(), "bool")
                .map_err(|e| e.to_string())?;
            return Ok(Some(truth.into()));
        }
        Ok(Some(result))
    }

    // say, echo and quit are built in; they print their arguments back to back
    fn fn_call(&mut self, name: &str, arguments: &[Node]) -> Res<()> {
        // Imported functions win over the built in ones
        if let Some(func) = self.imported.get(name).copied() {
            self.std_call(func, arguments)?;
            return Ok(());
        }

        let (newline, to_stderr) = match name {
            "say" => (true, false),
            "echo" => (false, false),
            "quit" => (true, true),
            _ => return Err(format!("Unknown function '{}'", name)),
        };

        let mut format = String::new();
        let mut args: Vec<BasicMetadataValueEnum<'ctx>> = vec![];

        for argument in arguments {
            let val = self.expression(argument)?;
            match val {
                BasicValueEnum::PointerValue(_) => {
                    format.push_str("%s");
                    args.push(val.into());
                }
                BasicValueEnum::FloatValue(_) => {
                    format.push_str("%f");
                    args.push(val.into());
                }
                BasicValueEnum::IntValue(int) => {
                    // Everything is widened to 64 bits for printf
                    let wide = self
                        .builder
                        .build_int_s_extend_or_bit_cast(int, self.context.i64_type(), "wide")
                        .map_err(|e| e.to_string())?;
                    format.push_str("%lld");
                    args.push(wide.into());
                }
                _ => return Err(format!("Cannot print argument of '{}'", name)),
            }
        }
        if newline {
            format.push('\n');
        }

        let fmt = self
            .builder
            .build_global_string_ptr(&format, "fmt")
            .map_err(|e| e.to_string())?
            .as_pointer_value();

        if to_stderr {
            let dprintf = self.libc("dprintf", &[self.context.i32_type().into(), self.ptr_type().into()], true);
            let mut call_args: Vec<BasicMetadataValueEnum<'ctx>> = vec![self.context.i32_type().const_int(2, false).into(), fmt.into()];
            call_args.extend(args);
            self.builder.build_call(dprintf, &call_args, "").map_err(|e| e.to_string())?;

            let exit = self.libc("exit", &[self.context.i32_type().into()], false);
            let code = self.context.i32_type().const_int(1, false);
            self.builder.build_call(exit, &[code.into()], "").map_err(|e| e.to_string())?;
            self.builder.build_unreachable().map_err(|e| e.to_string())?;

            // Anything after quit goes into a fresh (dead) block so the IR stays valid
            let after = self.new_block("after_quit");
            self.builder.position_at_end(after);
        } else {
            let printf = self.libc("printf", &[self.ptr_type().into()], true);
            let mut call_args: Vec<BasicMetadataValueEnum<'ctx>> = vec![fmt.into()];
            call_args.extend(args);
            self.builder.build_call(printf, &call_args, "").map_err(|e| e.to_string())?;
        }
        Ok(())
    }

    fn to_bool(&self, val: BasicValueEnum<'ctx>) -> Res<IntValue<'ctx>> {
        match val {
            BasicValueEnum::IntValue(int) => {
                if int.get_type().get_bit_width() == 1 {
                    Ok(int)
                } else {
                    self.builder
                        .build_int_compare(IntPredicate::NE, int, int.get_type().const_zero(), "tobool")
                        .map_err(|e| e.to_string())
                }
            }
            _ => Err("Expected an integer or boolean value".to_string()),
        }
    }

    fn expression(&mut self, node: &Node) -> Res<BasicValueEnum<'ctx>> {
        match node {
            Node::Integer { literal, bits } => {
                let width: u32 = bits.parse().map_err(|_| format!("Bad integer width '{}'", bits))?;
                Ok(self.context.custom_width_int_type(width).const_int(*literal as u64, true).into())
            }
            Node::Float { literal, .. } => Ok(self.context.f64_type().const_float(*literal).into()),
            Node::Str { literal, .. } => Ok(self
                .builder
                .build_global_string_ptr(literal, "str")
                .map_err(|e| e.to_string())?
                .as_pointer_value()
                .into()),
            Node::Identifier { identifier } => {
                let var = self.vars.get(identifier).ok_or(format!("Unknown variable '{}'", identifier))?;
                self.builder.build_load(var.ty, var.ptr, identifier).map_err(|e| e.to_string())
            }
            Node::UnaryOperation { operator, operand } => {
                let val = self.expression(operand)?;
                self.unary(operator, val)
            }
            Node::BinaryOperation { operator, l_operand, r_operand } => {
                let l = self.expression(l_operand)?;
                let r = self.expression(r_operand)?;
                self.binary(operator, l, r)
            }
            Node::FnCall { identifier, arguments } => {
                let func = self.imported.get(identifier.as_str()).copied();
                match func {
                    Some(func) => self
                        .std_call(func, arguments)?
                        .ok_or(format!("Function '{}' does not produce a value", identifier)),
                    None if matches!(identifier.as_str(), "say" | "echo" | "quit") => {
                        Err(format!("Function '{}' does not produce a value", identifier))
                    }
                    None => Err(format!("Unknown function '{}', is its module imported with use?", identifier)),
                }
            }
            _ => Err("Statement used as a value".to_string()),
        }
    }

    fn unary(&self, operator: &str, val: BasicValueEnum<'ctx>) -> Res<BasicValueEnum<'ctx>> {
        let b = &self.builder;
        let err = |e: inkwell::builder::BuilderError| e.to_string();
        match (operator, val) {
            ("tokSub", BasicValueEnum::IntValue(v)) => Ok(b.build_int_neg(v, "neg").map_err(err)?.into()),
            ("tokSub", BasicValueEnum::FloatValue(v)) => Ok(b.build_float_neg(v, "neg").map_err(err)?.into()),
            ("tokNot", v) => {
                let truth = self.to_bool(v)?;
                Ok(b.build_not(truth, "not").map_err(err)?.into())
            }
            ("tokBitNot", BasicValueEnum::IntValue(v)) => Ok(b.build_not(v, "bitnot").map_err(err)?.into()),
            _ => Err(format!("Unsupported unary operator {}", operator)),
        }
    }

    fn binary(&self, operator: &str, l: BasicValueEnum<'ctx>, r: BasicValueEnum<'ctx>) -> Res<BasicValueEnum<'ctx>> {
        let b = &self.builder;
        let err = |e: inkwell::builder::BuilderError| e.to_string();

        // Logical operators work on truthiness of either side
        if operator == "tokAnd" || operator == "tokOr" {
            let (l, r) = (self.to_bool(l)?, self.to_bool(r)?);
            let out = if operator == "tokAnd" { b.build_and(l, r, "and") } else { b.build_or(l, r, "or") };
            return Ok(out.map_err(err)?.into());
        }

        match (l, r) {
            (BasicValueEnum::IntValue(l), BasicValueEnum::IntValue(r)) => {
                if l.get_type() != r.get_type() {
                    return Err("Operands have different integer sizes".to_string());
                }
                let cmp = |p| b.build_int_compare(p, l, r, "cmp").map_err(err);
                let out: IntValue<'ctx> = match operator {
                    "tokAdd" => b.build_int_add(l, r, "add").map_err(err)?,
                    "tokSub" => b.build_int_sub(l, r, "sub").map_err(err)?,
                    "tokMul" => b.build_int_mul(l, r, "mul").map_err(err)?,
                    "tokDiv" => b.build_int_signed_div(l, r, "div").map_err(err)?,
                    "tokMod" => b.build_int_signed_rem(l, r, "mod").map_err(err)?,
                    "tokBitAnd" => b.build_and(l, r, "band").map_err(err)?,
                    "tokBitOr" => b.build_or(l, r, "bor").map_err(err)?,
                    "tokBitXor" => b.build_xor(l, r, "bxor").map_err(err)?,
                    "tokShl" => b.build_left_shift(l, r, "shl").map_err(err)?,
                    "tokShr" => b.build_right_shift(l, r, true, "shr").map_err(err)?,
                    "tokEq" => cmp(IntPredicate::EQ)?,
                    "tokNeq" => cmp(IntPredicate::NE)?,
                    "tokGt" => cmp(IntPredicate::SGT)?,
                    "tokGte" => cmp(IntPredicate::SGE)?,
                    "tokLt" => cmp(IntPredicate::SLT)?,
                    "tokLte" => cmp(IntPredicate::SLE)?,
                    _ => return Err(format!("Unsupported integer operator {}", operator)),
                };
                Ok(out.into())
            }
            (BasicValueEnum::FloatValue(l), BasicValueEnum::FloatValue(r)) => {
                let cmp = |p| b.build_float_compare(p, l, r, "fcmp").map_err(err);
                match operator {
                    "tokAdd" => Ok(b.build_float_add(l, r, "fadd").map_err(err)?.into()),
                    "tokSub" => Ok(b.build_float_sub(l, r, "fsub").map_err(err)?.into()),
                    "tokMul" => Ok(b.build_float_mul(l, r, "fmul").map_err(err)?.into()),
                    "tokDiv" => Ok(b.build_float_div(l, r, "fdiv").map_err(err)?.into()),
                    "tokMod" => Ok(b.build_float_rem(l, r, "frem").map_err(err)?.into()),
                    "tokEq" => Ok(cmp(FloatPredicate::OEQ)?.into()),
                    "tokNeq" => Ok(cmp(FloatPredicate::ONE)?.into()),
                    "tokGt" => Ok(cmp(FloatPredicate::OGT)?.into()),
                    "tokGte" => Ok(cmp(FloatPredicate::OGE)?.into()),
                    "tokLt" => Ok(cmp(FloatPredicate::OLT)?.into()),
                    "tokLte" => Ok(cmp(FloatPredicate::OLE)?.into()),
                    _ => Err(format!("Unsupported float operator {}", operator)),
                }
            }
            _ => Err(format!("Unsupported operand types for {}", operator)),
        }
    }
}

fn compile(json_path: &str, ir_path: &str) -> Res<()> {
    let json = fs::read_to_string(json_path).map_err(|e| format!("Cannot read {}: {}", json_path, e))?;
    let ast: Vec<Node> = serde_json::from_str(&json).map_err(|e| format!("Bad AST json: {}", e))?;

    let context = Context::create();
    let mut cg = Codegen::new(&context, "min");
    cg.statements(&ast)?;
    let module = cg.finish()?;

    module.print_to_file(ir_path).map_err(|e| format!("Cannot write {}: {}", ir_path, e.to_string()))
}

// usage: codegen <ast.json> <output.ll>
fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() != 3 {
        eprintln!("usage: codegen <ast.json> <output.ll>");
        process::exit(2);
    }

    if let Err(message) = compile(&args[1], &args[2]) {
        eprintln!("codegen error: {}", message);
        process::exit(1);
    }
}
