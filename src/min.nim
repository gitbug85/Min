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

proc getArgs(command: var string, path: var string) =
  var p = initOptParser()

  while true:
    p.next()

    case p.kind
    of cmdEnd:
      break

    of cmdShortOption, cmdLongOption:
      discard

    of cmdArgument:
      if command == "":
        command = p.key
      elif command == "t" or command == "c" and path == "":
        path = p.key
      else:
        quit("Unexpected argument: " & p.key, 1)

proc main() =
  var command = ""
  var path = ""

  getArgs(command, path)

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