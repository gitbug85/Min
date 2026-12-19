use inkwell::IntPredicate;
use inkwell::context::Context;

fn main() {
    let context = Context::create();
    let module = context.create_module("addition");
    let builder = context.create_builder();

    // Define the function signature: i32 (i32, i32)
    let i32_type = context.i32_type();
    let fn_type = i32_type.fn_type(&[i32_type.into(), i32_type.into()], false);

    // Create the function
    let function = module.add_function("add", fn_type, None);

    // Create the entry basic block
    let entry = context.append_basic_block(function, "entry");
    builder.position_at_end(entry);

    // Get function parameters
    let a = function.get_nth_param(0).unwrap().into_int_value();
    let b = function.get_nth_param(1).unwrap().into_int_value();

    // Generate addition instruction
    let sum = builder.build_int_add(a, b, "sum").unwrap();

    // Return the result
    builder.build_return(Some(&sum)).unwrap();

    // Print generated LLVM IR
    println!("{}", module.print_to_string().to_string());

    // Verify the generated module
    assert!(module.verify().is_ok());
}
