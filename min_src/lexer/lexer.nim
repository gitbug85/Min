import std/strutils

type
  TokTy = enum
    tokNone, tokString, tokPath, tokRegex, tokIdent

  Tok* = object
    literal*: string
    col*: int
    ln*: int
    ty*: TokTy

proc splitByLines(content: string): seq[Tok] =
  var lineNum = 0

  for line in content.splitLines():
    result.add(Tok(literal: line, col: 0, ln: lineNum, ty: TokTy.tokNone))
    inc lineNum

proc getCompositeType(c: char): tuple[state: TokTy, tokTy: TokTy] =
  case c
  of '"': (TokTy.tokString, TokTy.tokString)
  of '\'': (TokTy.tokPath, TokTy.tokPath)
  of '`': (TokTy.tokRegex, TokTy.tokRegex)
  else: (TokTy.tokNone, TokTy.tokString)

proc handleDelimiter(c: char, backslashBefore: var bool, compositeStatus: var TokTy, lexeme: var string, newTokSeq: var seq[Tok], lineNum: int, charPos: int) =
  if backslashBefore:
    lexeme.add(c)
    return
  let (state, tokTy) = getCompositeType(c)
  if compositeStatus == state:
    compositeStatus = TokTy.tokNone
    newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: lineNum, ty: tokTy))
    lexeme = ""
  else:
    compositeStatus = state

proc processChar(c: char, backslashBefore: var bool, compositeStatus: var TokTy, lexeme: var string, newTokSeq: var seq[Tok], lineNum: int, charPos: int) =
  case c
  of '"', '\'', '`':
    handleDelimiter(c, backslashBefore, compositeStatus, lexeme, newTokSeq, lineNum, charPos)
  of '\\':
    backslashBefore = true
  of ' ', '\n':
      newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: lineNum, ty: TokTy.tokIdent))
      lexeme = ""
  else:
    lexeme.add(c)
    backslashBefore = false

proc splitBySpacing(tokSeq: seq[Tok]) =
  var newTokSeq: seq[Tok] = @[]

  for tok in tokSeq:
    var compositeStatus = TokTy.tokNone
    var backslashBefore = false
    var lexeme = ""
    var charPos = 0

    for c in tok.literal:
      processChar(c, backslashBefore, compositeStatus, lexeme, newTokSeq, tok.ln, charPos)
      inc charPos

  # For testing
  for tok in newTokSeq:
    echo tok.literal

proc lex*(content: cstring): int =
  var tokSeq = splitByLines($content)
  splitBySpacing(tokSeq)
  return 0
