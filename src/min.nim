import std/[parseopt, strformat, osproc, json, os]
import tokenizer/tokenizer
import ast/ast

proc transpile(path: string): string =
  if path == "":
    quit("Usage: min <command t or c> <path>", 1)

  if not fileExists(path):
    quit "Min file not found at" & path

  let fileInfo = splitFile(path)
  if not (fileInfo.ext == ".min"):
    quit "Incorrect file extension! The path is: " & path

  let contents = readFile(path)

  var toks: seq[Tok] = tokenize(contents)
  var ast: seq[Node] = genAst(toks)

  var nim_path = changeFileExt(path, "nim")

  writeFile(nim_path, "")
  nim_path

var p = initOptParser()

var command = ""
var path = ""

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

if command == "t":
  let nim_path = transpile(path)
elif command == "c":
  let nim_path = transpile(path)
  if not fileExists(nim_path):
    quit "Nim file not found at" & nim_path
  let (output, exitCode) = execCmdEx(&"nim c {nim_path}")
  echo "Exit code: ", exitCode
  echo "Output:\n", output
  removeFile(nim_path)
else:
  quit("Unknown command: " & command, 1)
