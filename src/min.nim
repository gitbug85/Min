import std/[parseopt, strformat, osproc, json, os]
import tokenizer/tokenizer
# import ast/ast

proc transpile(path: string, debug: bool): string =
  if path == "":
    quit("Usage: min <command t or c> <path>", 1)

  if not fileExists(path):
    quit "Min file not found at" & path

  let fileInfo = splitFile(path)
  if not (fileInfo.ext == ".min"):
    quit "Incorrect file extension! The path is: " & path

  let contents = readFile(path)

  var toks: seq[Tok] = tokenize(contents)
  # var ast: seq[Node] = genAst(toks)

  var nim_path = changeFileExt(path, "nim")

  writeFile(nim_path, "")
  nim_path

proc printDebugStep(step_name: string, ok: bool, specifics: string) =
  if ok:
    echo "Step: ", step_name, " Status: [ OK ]: ", specifics
  else:
    quit("Step: " & step_name & " Status: [ ERROR ]: " & specifics)

proc getArgs(command: var string, option: var string, path: var string) =
  let count = paramCount()
  let step_name = "Verifying command line arguments"

  if count < 3:
    printDebugStep(step_name, false, "Wrong number of command line arguments")
  
  command = paramStr(1)
  option = paramStr(2)
  path = paramStr(3)

  printDebugStep(step_name, true, "Command: " & command & " Option: " & option & " Path: " & path)

proc main() =
  var command = ""
  var option = ""
  var path = ""

  getArgs(command, option, path)

  if command == "t":
    let nim_path = transpile(path, true)
  elif command == "c":
    let nim_path = transpile(path, true)
    if not fileExists(nim_path):
      quit "Nim file not found at" & nim_path
    let (output, exitCode) = execCmdEx(&"nim c {nim_path}")
    echo "Exit code: ", exitCode
    echo "Output:\n", output
    removeFile(nim_path)
  else:
    quit("Unknown command: " & command, 1)

main()