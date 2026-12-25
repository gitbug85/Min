import std/[strutils, osproc, json, os]
import tokenizer/tokenizer
import ast/ast

type
  CompileMode {.pure.} = enum
    printProcMode, llMode, sizeMode, justCompile

var mode = CompileMode.justCompile

proc printDebugStep(step_name: string, ok: bool, specifics: string) =
  if ok and mode != CompileMode.printProcMode:
    return
  let arguments = " \"" & step_name & "\" " & $ok & " \"" & specifics & "\" "
  let selfPath = getAppFilename()
  let parent = parentDir(selfPath)
  let (output, exitCode) = execCmdEx((parent / "ok_or_error") & arguments)
  echo output
  if not ok:
    quit(1)

proc getArgs(command: var string, option: var string, path: var string) =
  let count = paramCount()
  let step_name = "Verifying command line arguments"

  # min <command> [option] <path>
  if count < 2 or count > 3:
    printDebugStep(step_name, false, "Usage: min <command> [-d] <path>")

  command = paramStr(1)
  if count == 3:
    option = paramStr(2)
    if option == "--printproc":
      mode = CompileMode.printProcMode
    elif option == "--ll":
      mode = CompileMode.llMode
    elif option == "--size":
      mode = CompileMode.sizeMode
    else:
      printDebugStep(step_name, false, "Unknown option. \\\"" & option & "\\\"")
  path = paramStr(count)

  printDebugStep(step_name, true, "Command: " & command & " Option: " & option & " Path: " & path)

proc verifyPath(path: string) =
  let step_name = "Verifying path"
  if not fileExists(path):
    printDebugStep(step_name, false, "File does not exist at that location. \\\"" & path & "\\\"")
  let (_, filename, ext) = splitFile(path)
  if ext != ".min":
    printDebugStep(step_name, false, "File must have .min extension. \\\"" & filename & ext & "\\\"")

  printDebugStep(step_name, true, "File exists and the extension is correct")

proc debugPrintOffTokens(toks: seq[Tok]) =
  let printer = parentDir(getAppFilename()) / "print_token_data"
  for tok in toks:
    # escape makes whitespace tokens (tab, newline) visible
    let arguments = " " & quoteShell(escape(tok.literal)) &
      " " & quoteShell($tok.ty) &
      " " & quoteShell($tok.ln) &
      " " & quoteShell($tok.col)
    let (output, _) = execCmdEx(printer & arguments)
    echo output

proc printAstNode(indent: string, label: string, details: string) =
  let printer = parentDir(getAppFilename()) / "print_ast_node"
  let arguments = " " & quoteShell(indent) &
    " " & quoteShell(label) &
    " " & quoteShell(details)
  let (output, _) = execCmdEx(printer & arguments)
  echo output

# Prints a node and then recurses into its children, one tab deeper each time
proc debugPrintAst(node: Node, depth: int = 0) =
  let indent = "\t".repeat(depth)

  if node.isNil:
    printAstNode(indent, "NIL", "the parser returned no node here")
    return

  if node of Assignment:
    let n = Assignment(node)
    printAstNode(indent, node.name, "identifier: " & n.identifier &
      ", mutable: " & $n.mutable & ", castable: " & $n.castable)
    debugPrintAst(n.value, depth + 1)
  elif node of Identifier:
    printAstNode(indent, node.name, "identifier: " & Identifier(node).identifier)
  elif node of String:
    let n = String(node)
    printAstNode(indent, node.name, "literal: " & escape(n.literal) & ", dynamic: " & $n.dynamic)
  elif node of Integer:
    let n = Integer(node)
    printAstNode(indent, node.name, "literal: " & $n.literal & ", bits: " & n.bits)
  elif node of Float:
    let n = Float(node)
    printAstNode(indent, node.name, "literal: " & $n.literal & ", bits: " & n.bits)
  elif node of FnCall:
    let n = FnCall(node)
    printAstNode(indent, node.name, "identifier: " & n.identifier)
    for arg in n.arguments:
      debugPrintAst(arg, depth + 1)
  elif node of If:
    let n = If(node)
    printAstNode(indent, node.name, "")
    debugPrintAst(n.condition, depth + 1)
    for child in n.body:
      debugPrintAst(child, depth + 1)
  elif node of BinaryOperation:
    let n = BinaryOperation(node)
    printAstNode(indent, node.name, "operator: " & $n.operator)
    debugPrintAst(n.lOperand, depth + 1)
    debugPrintAst(n.rOperand, depth + 1)
  elif node of Parameter:
    let n = Parameter(node)
    printAstNode(indent, node.name, "identifier: " & n.identifier & ", type: " & n.ty)
  elif node of Procedure:
    let n = Procedure(node)
    printAstNode(indent, node.name, "identifier: " & n.identifier & ", returns: " & n.returnTy)
    for parameter in n.parameters:
      debugPrintAst(parameter, depth + 1)
    for child in n.body:
      debugPrintAst(child, depth + 1)
  elif node of Return:
    printAstNode(indent, node.name, "")
    debugPrintAst(Return(node).value, depth + 1)
  elif node of Use:
    printAstNode(indent, node.name, "path: " & Use(node).path)
  elif node of UnaryOperation:
    let n = UnaryOperation(node)
    printAstNode(indent, node.name, "operator: " & $n.operator)
    debugPrintAst(n.operand, depth + 1)
  else:
    printAstNode(indent, node.name, "")

proc debugPrintAstNodes(nodes: seq[Node]) =
  for node in nodes:
    debugPrintAst(node)

proc main() =
  var command = ""
  var option = ""
  var path = ""

  getArgs(command, option, path)
  verifyPath(path)

  if command == "c": # Compile
    let contents = cstring(readFile(path))
    var toks: seq[Tok] = tokenize(contents)
    if mode == CompileMode.printProcMode:
      debugPrintOffTokens(toks)
    var ast: seq[Node] = genAst(toks)
    if mode == CompileMode.printProcMode:
      debugPrintAstNodes(ast)

    # The AST goes to the Rust codegen as json, which writes LLVM IR using inkwell
    let step_name = "Generating LLVM"
    let json_path = changeFileExt(path, "json")
    let ll_path = changeFileExt(path, "ll")
    let exe_path = changeFileExt(path, "")
    let codegen = parentDir(getAppFilename()) / "codegen"

    writeFile(json_path, pretty(toJson(ast)))
    let (cgOutput, cgExit) = execCmdEx(quoteShell(codegen) & " " & quoteShell(json_path) & " " & quoteShell(ll_path))
    removeFile(json_path)
    if cgExit != 0:
      printDebugStep(step_name, false, cgOutput.strip().replace("\"", "\\\""))
    if mode == CompileMode.printProcMode:
      printDebugStep(step_name, true, "Wrote " & ll_path)

    # --ll: show the generated LLVM IR and stop, nothing is linked or left on disk
    if mode == CompileMode.llMode:
      stdout.write(readFile(ll_path))
      removeFile(ll_path)
      quit(0)

    # The standard library (bin/std.a) is a Rust static library, so Rust's runtime needs these
    # and bin/nim_std.a is the part of the standard library written in Nim
    let stdLib = parentDir(getAppFilename()) / "std.a"
    let nimStdLib = parentDir(getAppFilename()) / "nim_std.a"
    # A plain compile drops unused code and strips symbols and debug info (the Rust std ships
    # megabytes of it). --size uses the same flags so it reports the size of the real binary,
    # the other modes keep symbols and debug info.
    var shrinkFlags = ""
    if mode in {CompileMode.justCompile, CompileMode.sizeMode}:
      shrinkFlags = " -Wl,--gc-sections -s"
    let (clangOutput, clangExit) = execCmdEx("clang -Wno-override-module -o " & quoteShell(exe_path) & " " &
      quoteShell(ll_path) & " " & quoteShell(stdLib) & " " & quoteShell(nimStdLib) & " -lpthread -ldl -lm" & shrinkFlags)
    removeFile(ll_path)
    if clangExit != 0:
      printDebugStep("Compiling LLVM", false, clangOutput.strip().replace("\"", "\\\""))
    if mode == CompileMode.printProcMode:
      printDebugStep("Compiling LLVM", true, "Wrote " & exe_path)

    # --size: the binary is built as usual, then its size in MB (1 MB = 1024 * 1024 bytes) is printed
    if mode == CompileMode.sizeMode:
      let megabytes = float(getFileSize(exe_path)) / (1024.0 * 1024.0)
      echo formatFloat(megabytes, ffDecimal, 2), " MB"
  else:
    quit("Unknown command: " & command, 1)

main()
