import std/parseopt
import tokens
import nim_gen
import std/strformat
import osproc
import lexer
import std/json
import os
import animate
import codegen

# Returns the new nim path
proc transpile(path: string): string =
  if path == "":
    quit("Usage: min <command t or c> <path>", 1)

  if not fileExists(path):
    quit "File not found!"

  let fileInfo = splitFile(path)
  if not (fileInfo.ext == ".min"):
    quit "Incorrect file extension!"
  var lexemes: seq[Segment] = lex(path)
  var tokens: seq[Token] = tokenize(lexemes)

  for tok in tokens:
    echo tok.kind

  # Testing out ast here until ready
  # var nim_code = lower(tokens, "nim")
  # echo nim_code

  var content = llower(tokens, "nim")
  let parent = parentDir(path)
  let (_, stem, _) = splitFile(path)
  let basename = stem & ".nim"
  let full_path = parent / basename
  animate(true, 500)
  writeFile(full_path, content)
  full_path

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
  echo nim_path
elif command == "c":
  let nim_path = transpile(path)
  echo nim_path
  if not fileExists(nim_path):
    quit "File not found!"
  let (output, exitCode) = execCmdEx(&"nim c {nim_path}")
  echo "Exit code: ", exitCode
  echo "Output:\n", output
  removeFile(nim_path)
else:
  quit("Unknown command: " & command, 1)
