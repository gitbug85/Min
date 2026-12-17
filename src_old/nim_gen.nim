import tokens
import std/strformat
import tables
import std/os
import std/strutils
import process_transpiler

type
  Transpiler = object
    scope: Table[string, bool] # Identifier to mutability
    content: string

proc emit_whitespace(tp: var Transpiler, tokens: var seq[Token]): int =
  var newlines_removed = false
  var count = 0;
  while not newlines_removed:
    var cur = tokens[0]
    if cur.kind == "NEWLINE":
      tp.content.add(cur.value)
      count += 1
      tokens.delete(0)
    elif cur.kind == "TAB":
      tp.content.add("  ")
      tokens.delete(0)
    else:
      newlines_removed = true
  return count

proc expect_value(tp: var Transpiler, tokens: var seq[Token])

proc emit_arguments(tp: var Transpiler, tokens: var seq[Token]) =
  var cur = tokens[0]
  if cur.kind == "LEFT_PAREN":
    tp.content.add(cur.value)
    tokens.delete(0)
  else:
    return

  var parsing = true
  while parsing:
    expect_value(tp, tokens)
    var cur = tokens[0]

    if cur.kind == "RIGHT_PAREN":
      tp.content.add(cur.value)
      tokens.delete(0)
      break
    elif cur.kind != "COMMA":
      quit("Error: Expected comma after value")
    else:
      # Must be comma
      tp.content.add(cur.value)
      tokens.delete(0)

proc expect_value(tp: var Transpiler, tokens: var seq[Token]) =
  var cur = tokens[0]
  if cur.kind == "INT":
    tp.content.add(fmt"{cur.value}")
    tokens.delete(0)
  elif cur.kind == "STRING":
    tp.content.add(&"cstring({cur.value})")
    tokens.delete(0)
  elif cur.kind == "IDENT":
    if tokens[1].kind == "LEFT_PAREN":
      tp.content.add(processes.getOrDefault(cur.value, cur.value))
    else:
      tp.content.add(cur.value)
    tokens.delete(0)
    emit_arguments(tp, tokens)
  else:
    quit(fmt"Error: Expected value found {cur.kind}")

proc expect_equal(tp: var Transpiler, tokens: var seq[Token]) =
  var cur = tokens[0]
  if cur.kind != "EQUAL":
    quit(fmt"Error: Expected EQUAL found {cur.kind}")
  tp.content.add(fmt"= ")
  tokens.delete(0)

proc expect_assignment(tp: var Transpiler, tokens: var seq[Token], mutable: bool) =
  var cur = tokens[0]
  if cur.kind != "IDENT":
    quit(fmt"Error: Expected IDENT found {cur.kind}")
  if tp.scope.hasKey(cur.value):
    if tp.scope[cur.value] == false:
      quit(fmt"Error: Cannot change immutable variable {cur.value}")
    tp.content.add(&"{cur.value} ")
  else:
    if mutable:
      tp.content.add(&"var {cur.value} ")
      tp.scope[cur.value] = mutable
    else:
      tp.content.add(&"let {cur.value} ")
      tp.scope[cur.value] = mutable

  tokens.delete(0)
  expect_equal(tp, tokens)
  expect_value(tp, tokens)

proc expect_statement(tp: var Transpiler, tokens: var seq[Token]) =
  var cur = tokens[0]
  if cur.kind == "IDENT":
    expect_assignment(tp, tokens, false)
  elif cur.kind == "MUTABLE":
    tokens.delete(0)
    expect_assignment(tp, tokens, true)
  elif cur.kind == "SAY":
    tp.content.add("rsSay(")
    tokens.delete(0)
    expect_value(tp, tokens)
    tp.content.add(")")
  elif cur.kind == "ECHO":
    tp.content.add("nimEcho(")
    tokens.delete(0)
    expect_value(tp, tokens)
    tp.content.add(")")
  elif cur.kind == "QUIT":
    tp.content.add("nimQuit(")
    tokens.delete(0)
    expect_value(tp, tokens)
    tp.content.add(")")
  elif cur.kind == "IF":
    tp.content.add("if ")
    tokens.delete(0)
    cur = tokens[0]
    expect_value(tp, tokens)
    cur = tokens[0]
    if cur.kind != "COLON":
      quit("Error: Expected colon at end of if statement")
    tp.content.add(":")
    tokens.delete(0)
  elif cur.kind == "UTILITY":
      tokens.delete(0)
      cur = tokens[0]

      var path = findExe("min")
      var parent = parentDir(parentDir(path)) / "src_old"
      var standard_library = parent / "std" / (cur.value & ".a")

      if cur.value.startsWith("nim"):
        tp.content.add("importAbsolutePath(\"" & (parent / "std" / cur.value) & "\")")
        tokens.delete(0)
        return
      if cur.value.startsWith("ffi"):
        tp.content.add("{.passL: \"" & (parent / "std" / "math" / "target" / "release" / "libmath.a") & "\".}\n")
        tokens.delete(0)
      else:
        tp.content.add("{.passL: \"" & standard_library & "\".}\n")

      if cur.value == "math":
        tp.content.add("""
proc rsAdd(a: int32, b: int32): int32 {.importc.}
proc rsSub(a: int32, b: int32): int32 {.importc.}
proc rsMult(a: int32, b: int32): int32 {.importc.}
proc rsIntDiv(a: int32, b: int32): int32 {.importc.}
proc rsStrToi32(s: cstring): int32 {.importc.}
""")
      elif cur.value == "nimPath":
        tp.content.add("""
proc nimJoinPath(p: cstring, o: cstring): cstring {.importc.}
proc nimParentDir(p: cstring): cstring {.importc.}
prc nimBasename(p: cstring): cstring {.importc.}
proc nimStem(p: cstring): cstring {.importc.}
proc mimExt(p: cstring): cstring {.importc.}
""")
      elif cur.value == "rsPath":
        tp.content.add("""
proc rsIsFile(path: cstring): bool {.importc.}
proc rsIsDir(path: cstring): bool {.importc.}
proc rsHasExtOf(path: cstring, ext: cstring): bool {.importc.}
""")
      elif cur.value == "string":
        tp.content.add("""
proc rsStrLen(s: cstring): csize_t {.importc.}
proc rsStrEq(a: cstring, b: cstring): bool {.importc.}
proc rsStrDup(s: cstring): cstring {.importc.}
proc rsStrFree(s: cstring) {.importc.}
proc rsStrConcat(a: cstring, b: cstring): cstring {.importc.}
proc rsi32ToStr(value: int32): cstring {.importc.}
""")
      elif cur.value == "io":
        tp.content.add("""
proc rsSay(s: cstring) {.cdecl, importc.}
proc rsArgCount(): csize_t {.importc.}
proc rsArg(index: csize_t): cstring {.importc.}
""")
      elif cur.value == "nimEcho":
        tp.content.add("""
proc nimEcho(s: cstring) {.cdecl, importc.}
""")
      elif cur.value == "nimQuit":
        tp.content.add("""
proc nimQuit(s: cstring) {.cdecl, importc.}
""")
      elif cur.value == "nimNot":
        tp.content.add("""
proc nimNot(b: bool) {.cdecl, importc.}
""")
      elif cur.value == "ansiColors":
        tp.content.add("""
proc rsColorRed(s: cstring): cstring {.cdecl, importc.}
proc rsColorGreen(s: cstring): cstring {.cdecl, importc.}
proc rsColorBlue(s: cstring): cstring {.cdecl, importc.}
proc rsColorYellow(s: cstring): cstring {.cdecl, importc.}
proc rsColorBrightYellow(s: cstring): cstring {.cdecl, importc.}
proc rsColorReset(s: cstring): cstring {.cdecl, importc.}
""")
      elif cur.value == "ffiMath":
        tp.content.add("""
proc intAdd(a: int32, b: int32): int32 {.importc.}
proc intSub(a: int32, b: int32): int32 {.importc.}
proc intDiv(a: int32, b: int32): int32 {.importc.}
proc intMult(a: int32, b: int32): int32 {.importc.}
""")
      tokens.delete(0)
  elif cur.kind == "USE":
    tokens.delete(0)
    cur = tokens[0]
    tp.content.add(&"import {cur.value}")
    tokens.delete(0)
  else:
    quit(fmt"Error: Expected identifier found {cur.kind}")

proc transpile(tp: var Transpiler, tokens: var seq[Token]): string =
  var found_end_of_file = false
  while not found_end_of_file:
    var newlines = emit_whitespace(tp, tokens)
    let cur = tokens[0]
    if cur.kind == "EOF":
      found_end_of_file = true
      break
    expect_statement(tp, tokens)

  tp.content

# Target is either LLVM IR or Nim
proc llower*(tokens: var seq[Token], target: string): string =
  # Either transpile to Nim or generate LLVM IR (codegen)
  if target == "llvm":
    return ""
  else:
    var transpiler = Transpiler(
      scope: initTable[string, bool](),
      content: """import std/macros
macro importAbsolutePath(path: static[string]): untyped =
  result = newTree(nnkImportStmt, newLit(path))
"""
    )
    return transpile(transpiler, tokens)
