import std/[strutils, re]

type
  TokTy* = enum
    tokNone, tokString, tokPath, tokRegex, tokIdent

  Tok* = object
    literal*: string
    col*: int
    ln*: int
    ty*: TokTy

proc splitByLines*(content: string): seq[Tok] =
  var lineNum = 0

  for line in content.splitLines():
    result.add(Tok(literal: line, col: 0, ln: lineNum, ty: TokTy.tokNone))
    inc lineNum

proc getCompositeType*(c: char): tuple[state: TokTy, tokTy: TokTy] =
  case c
  of '"': (TokTy.tokString, TokTy.tokString)
  of '\'': (TokTy.tokPath, TokTy.tokPath)
  of '`': (TokTy.tokRegex, TokTy.tokRegex)
  else: (TokTy.tokNone, TokTy.tokString)

proc handleDelimiter*(c: char, backslashBefore: var bool, compositeStatus: var TokTy, lexeme: var string, newTokSeq: var seq[Tok], lineNum: int, charPos: int) =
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

proc processChar*(c: char, backslashBefore: var bool, compositeStatus: var TokTy, lexeme: var string, newTokSeq: var seq[Tok], lineNum: int, charPos: int, inComment: var bool) =
  case c
  of '"', '\'', '`':
    if inComment:
      return
    handleDelimiter(c, backslashBefore, compositeStatus, lexeme, newTokSeq, lineNum, charPos)
  of '\\':
    if inComment:
      return
    backslashBefore = true
  of ' ', '\n':
    if inComment:
      return
    if compositeStatus in {tokString, tokPath, tokRegex}:
      lexeme &= c
    else:
      newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: lineNum, ty: TokTy.tokIdent))
      lexeme = ""
      inComment = false
  of '#':
    if compositeStatus in {tokString, tokPath, tokRegex}:
      lexeme &= c
    else:
      inComment = true
  else:
    if inComment:
      return
    lexeme.add(c)
    backslashBefore = false

proc splitBySpacing*(tokSeq: var seq[Tok]) =
  var newTokSeq: seq[Tok] = @[]
  var tokPos = 0
  var charPos = 0
  var lexeme = ""

  for tok in tokSeq:
    var compositeStatus = TokTy.tokNone
    var backslashBefore = false
    var inComment = false

    for c in tok.literal:
      processChar(c, backslashBefore, compositeStatus, lexeme, newTokSeq, tok.ln, charPos, inComment)
      inc charPos

    if tokPos == len(tokSeq)-1:
      if lexeme != "":
        newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: tok.ln, ty: TokTy.tokIdent))

    inc tokPos

  tokSeq = newTokSeq

proc isInt*(s: string): bool =
  result = s.match(re"^(0|[1-9][0-9]*)$")

proc isIntAcceptLeadingZeros*(s: string): bool =
  result = s.match(re"^[0-9]+$")

proc isFloat*(s: string): bool =
  let parts = s.split('.')
  result = parts.len == 2 and isInt(parts[0]) and isIntAcceptLeadingZeros(parts[1])

proc labelNums*(tokSeq: var seq[Tok]) =
  var newTokSeq: seq[Tok] = @[]

  for tok in tokSeq:
    if isInt(tok.literal):
      echo "Found integer"
    if isFloat(tok.literal):
      echo "Found float"

  tokSeq = newTokSeq

proc lex*(content: cstring): seq[Tok] =
  var tokSeq = splitByLines($content)
  splitBySpacing(tokSeq)

  tokSeq
