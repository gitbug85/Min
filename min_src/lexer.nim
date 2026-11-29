import std/strutils

type
  TokTy = enum
    none, string, path, regex, ident

type
  PosTok* = object
    val*: string
    col*: int
    ln*: int
    ty*: TokTy

proc splitByLines(content: string): seq[PosTok] =
  var lineNum = 0

  for line in content.splitLines():
    result.add(PosTok(val: line, col: 0, ln: lineNum, ty: TokTy.none))
    inc lineNum

proc getCompositeType(c: char): tuple[state: TokTy, tokTy: TokTy] =
  case c
  of '"': (TokTy.string, TokTy.string)
  of '\'': (TokTy.path, TokTy.path)
  of '`': (TokTy.regex, TokTy.regex)
  else: (TokTy.none, TokTy.string)

proc handleDelimiter(c: char, backslashBefore: var bool, compositeStatus: var TokTy, lexeme: var string, newTokSeq: var seq[PosTok], lineNum: int, charPos: int) =
  if backslashBefore:
    lexeme.add(c)
    return
  let (state, tokTy) = getCompositeType(c)
  if compositeStatus == state:
    compositeStatus = TokTy.none
    newTokSeq.add(PosTok(val: lexeme, col: charPos, ln: lineNum, ty: tokTy))
    lexeme = ""
  else:
    compositeStatus = state

proc processChar(c: char, backslashBefore: var bool, compositeStatus: var TokTy, lexeme: var string, newTokSeq: var seq[PosTok], lineNum: int, charPos: int) =
  case c
  of '"', '\'', '`':
    handleDelimiter(c, backslashBefore, compositeStatus, lexeme, newTokSeq, lineNum, charPos)
  of '\\':
    backslashBefore = true
  of ' ', '\n':
      newTokSeq.add(PosTok(val: lexeme, col: charPos, ln: lineNum, ty: TokTy.ident))
      lexeme = ""
  else:
    lexeme.add(c)
    backslashBefore = false

proc splitBySpacing(posTokSeq: seq[PosTok]) =
  var newTokSeq: seq[PosTok] = @[]

  for posTok in posTokSeq:
    var compositeStatus = TokTy.none
    var backslashBefore = false
    var lexeme = ""
    var charPos = 0

    for c in posTok.val:
      processChar(c, backslashBefore, compositeStatus, lexeme, newTokSeq, posTok.ln, charPos)
      inc charPos

  # For testing
  for tok in newTokSeq:
    echo tok.val

proc lex*(content: cstring): int =
  var posTokSeq = splitByLines($content)
  splitBySpacing(posTokSeq)
  return 0
