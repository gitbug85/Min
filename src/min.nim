import std/[parseopt, strformat, strutils, osproc, json, os]
import tokenizer/tokenizer
import ast/ast

proc printDebugStep(step_name: string, ok: bool, specifics: string) =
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

  if count < 3:
    printDebugStep(step_name, false, "Wrong number of command line arguments")

  command = paramStr(1)
  option = paramStr(2)
  path = paramStr(3)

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

proc main() =
  var command = ""
  var option = ""
  var path = ""

  getArgs(command, option, path)
  verifyPath(path)

  if command == "c": # Compile
    let contents = readFile(path)
    var toks: seq[Tok] = tokenize(contents)
    debugPrintOffTokens(toks)
    var ast: seq[Node] = genAst(toks)

    let nim_path = changeFileExt(path, "nim")
    writeFile(nim_path, "")

    if not fileExists(nim_path):
      quit "Nim file not found at" & nim_path
    let (output, exitCode) = execCmdEx(&"nim c {nim_path}")
    echo "Exit code: ", exitCode
    echo "Output:\n", output
    removeFile(nim_path)
  else:
    quit("Unknown command: " & command, 1)

main()
