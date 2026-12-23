import std/[strutils, re]

type
  TokTy* = enum
    # Temporary
    tokNone,

    # Values
    tokString, tokPath, tokRegex, tokIdent, tokInt, tokFlo,

    # Types
    tokInt8Ty, tokInt16Ty, tokInt32Ty, tokInt64Ty,

    # Arithmetic
    tokAdd, tokSub, tokMul, tokDiv, tokMod, tokPow,

    # Comparison
    tokAssign, tokEq, tokNeq,
    tokGt, tokGte, tokLt, tokLte,

    # Logical
    tokAnd, tokOr, tokNot,

    # Bitwise
    tokBitAnd, tokBitOr, tokBitXor, tokBitNot,
    tokShl, tokShr,

    # Compound assignment
    tokAddAssign, tokSubAssign,
    tokMulAssign, tokDivAssign, tokModAssign,

    # Increment / Decrement
    tokInc, tokDec,

    # Stack operations
    tokPush, tokPop,

    # Pointers
    tokDeref, tokAddressOf,

    # Statements
    tokIf, tokElif, tokElse, tokCase, tokOf,
    tokFor, tokIn, tokWhile, tokReturn, tokBreak, tokContinue,

    # Keywords
    tokMut, tokCast, tokMutCast, tokUse, tokFn, tokPrc,

    # Parenthesis
    tokLParen, tokRParen,

    # Separators
    tokComma, tokColon,

    # Concatination
    tokConcat, tokConcatAssign,

    # Whitespace
    tokTab, tokNewline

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
  of '`': (TokTy.tokPath, TokTy.tokPath)
  of '\'': (TokTy.tokRegex, TokTy.tokRegex)
  else: (TokTy.tokNone, TokTy.tokString)

proc handleDelimiter*(c: char, backslashBefore: var bool, compositeStatus: var TokTy, lexeme: var string, newTokSeq: var seq[Tok], lineNum: int, charPos: int) =
  if backslashBefore:
    lexeme.add(c)
    return
  let (state, tokTy) = getCompositeType(c)
  if compositeStatus != TokTy.tokNone and compositeStatus != state:
    # A different kind of quote inside a literal, like the ' in "it's", is just text
    lexeme.add(c)
    return
  if compositeStatus == state:
    compositeStatus = TokTy.tokNone
    newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: lineNum, ty: tokTy))
    lexeme = ""
  else:
    # Text right before an opening quote, like the call in f("x"), is its own token
    if lexeme != "":
      newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: lineNum, ty: TokTy.tokIdent))
      lexeme = ""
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
  of '\t':
    if inComment:
      return
    if compositeStatus in {tokString, tokPath, tokRegex}:
      lexeme &= c
    else:
      if lexeme != "":
        newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: lineNum, ty: TokTy.tokIdent))
        lexeme = ""
      newTokSeq.add(Tok(literal: "\t", col: charPos, ln: lineNum, ty: TokTy.tokTab))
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

const spacesPerIndent = 4

proc splitBySpacing*(tokSeq: var seq[Tok]) =
  var newTokSeq: seq[Tok] = @[]
  var charPos = 0
  var lexeme = ""

  for tok in tokSeq:
    var compositeStatus = TokTy.tokNone
    var backslashBefore = false
    var inComment = false

    # Leading spaces are indentation, spacesPerIndent of them make one tab token.
    # Lines that are only spaces are blank and carry no indentation.
    var leading = 0
    while leading < tok.literal.len and tok.literal[leading] == ' ':
      inc leading
    if leading > 0 and leading < tok.literal.len:
      if leading mod spacesPerIndent != 0:
        raise newException(ValueError, "Indent of " & $leading & " spaces is not a multiple of " &
          $spacesPerIndent & " (line " & $(tok.ln + 1) & ")")
      for i in 0 ..< leading div spacesPerIndent:
        newTokSeq.add(Tok(literal: "\t", col: charPos + i * spacesPerIndent, ln: tok.ln, ty: TokTy.tokTab))

    for i, c in tok.literal:
      if i < leading:
        inc charPos
        continue
      processChar(c, backslashBefore, compositeStatus, lexeme, newTokSeq, tok.ln, charPos, inComment)
      inc charPos

    if lexeme != "":
      newTokSeq.add(Tok(literal: lexeme, col: charPos, ln: tok.ln, ty: TokTy.tokIdent))
      lexeme = ""
    newTokSeq.add(Tok(literal: "\n", col: charPos, ln: tok.ln, ty: TokTy.tokNewline))

  tokSeq = newTokSeq

proc isInt*(s: string): bool =
  result = s.match(re"^(0|[1-9][0-9]*)$")

proc isIntAcceptLeadingZeros*(s: string): bool =
  result = s.match(re"^[0-9]+$")

proc isFloat*(s: string): bool =
  let parts = s.split('.')
  result = parts.len == 2 and isInt(parts[0]) and isIntAcceptLeadingZeros(parts[1])

proc isLiteral(tok: Tok): bool =
  tok.ty in {tokString, tokPath, tokRegex}

proc labelNums*(tokSeq: var seq[Tok]) =
  for tok in tokSeq.mitems:
    if tok.isLiteral:
      continue
    if isInt(tok.literal):
      tok.ty = TokTy.tokInt
    if isFloat(tok.literal):
      tok.ty = TokTy.tokFlo

proc splitByChars*(tokSeq: var seq[Tok]) =
  var newTokSeq: seq[Tok] = @[]
  let chars: seq[char] = @['(', ')', ',', ':']

  for tok in tokSeq:
    # Whitespace and string-like literals must not be split
    if tok.ty in {tokTab, tokNewline, tokString, tokPath, tokRegex}:
      newTokSeq.add(tok)
      continue

    var lexemes: seq[string] = @[]
    var lexeme = ""

    for c in tok.literal:
      if chars.contains(c):
        if lexeme != "":
          lexemes.add(lexeme)
        lexemes.add($c)
        lexeme = ""
      else:
        lexeme &= c

    if lexemes.len == 0:
      newTokSeq.add(tok)
      continue

    if lexeme != "":
      lexemes.add(lexeme)

    for lex in lexemes:
      newTokSeq.add(Tok(literal: lex, col: tok.col, ln: tok.ln, ty: tok.ty))

  tokSeq = newTokSeq

# In the future seperate more characters and then join them here for operators while labeling them
proc joinAndLabelOps(strings: seq[string], tokSeq: var seq[Tok]) =
  discard

proc labelOps*(tokSeq: var seq[Tok]) =
  for tok in tokSeq.mitems:
    if tok.isLiteral:
      continue
    case tok.literal
    # Arithmetic
    of "+": tok.ty = tokAdd
    of "-": tok.ty = tokSub
    of "*": tok.ty = tokMul
    of "/": tok.ty = tokDiv
    of "%": tok.ty = tokMod
    of "^": tok.ty = tokPow
    # Comparison
    of "=": tok.ty = tokAssign
    of "==": tok.ty = tokEq
    of "!=": tok.ty = tokNeq
    of ">": tok.ty = tokGt
    of ">=": tok.ty = tokGte
    of "<": tok.ty = tokLt
    of "<=": tok.ty = tokLte
    # Logical
    of "&": tok.ty = tokAnd
    of "|": tok.ty = tokOr
    of "!": tok.ty = tokNot
    # Bitwise
    of "and": tok.ty = tokBitAnd
    of "or": tok.ty = tokBitOr
    of "xor": tok.ty = tokBitXor
    of "not": tok.ty = tokBitNot
    # Shifts
    of "shl": tok.ty = tokShl
    of "shr": tok.ty = tokShr
    # Compound assignment
    of "+=": tok.ty = tokAddAssign
    of "-=": tok.ty = tokSubAssign
    of "*=": tok.ty = tokMulAssign
    of "/=": tok.ty = tokDivAssign
    of "%=": tok.ty = tokModAssign
    # Increment / Decrement
    of "++": tok.ty = tokInc
    of "--": tok.ty = tokDec
    # Stack operations
    of "<<": tok.ty = tokPush
    of ">>": tok.ty = tokPop
    # Pointers
    of "@": tok.ty = tokDeref
    of "<-": tok.ty = tokAddressOf
    # Strings
    of "w": tok.ty = tokConcat
    else:
      discard

proc labelStatements*(tokSeq: var seq[Tok]) =
  for tok in tokSeq.mitems:
    if tok.isLiteral:
      continue
    case tok.literal
    of "if": tok.ty = tokIf
    of "elif": tok.ty = tokElif
    of "else": tok.ty = tokElse
    of "case": tok.ty = tokCase
    of "of": tok.ty = tokOf
    of "for": tok.ty = tokFor
    of "in": tok.ty = tokIn
    of "while": tok.ty = tokWhile
    of "return": tok.ty = tokReturn
    of "break": tok.ty = tokBreak
    of "continue": tok.ty = tokContinue
    else: discard

proc labelKeywords*(tokSeq: var seq[Tok]) =
  for tok in tokSeq.mitems:
    if tok.isLiteral:
      continue
    case tok.literal
    of "mut": tok.ty = tokMut
    of "cast": tok.ty = tokCast
    of "mutcast": tok.ty = tokMutCast
    of "use": tok.ty = tokUse
    of "fn": tok.ty = tokFn
    of "prc": tok.ty = tokPrc
    else: discard

proc labelTypes*(tokSeq: var seq[Tok]) =
  for tok in tokSeq.mitems:
    if tok.isLiteral:
      continue
    case tok.literal
    of "i8": tok.ty = tokInt8Ty
    of "i16": tok.ty = tokInt16Ty
    of "i32": tok.ty = tokInt32Ty
    of "i64": tok.ty = tokInt64Ty
    else: discard

proc tokenize*(content: cstring): seq[Tok] =
  var tokSeq = splitByLines($content)
  splitBySpacing(tokSeq)
  splitByChars(tokSeq)
  labelNums(tokSeq)
  labelOps(tokSeq)
  labelStatements(tokSeq)
  labelKeywords(tokSeq)
  labelTypes(tokSeq)
  for tok in tokSeq.mitems:
    case tok.literal
    of "(": tok.ty = tokLParen
    of ")": tok.ty = tokRParen
    of ",": tok.ty = tokComma
    of ":": tok.ty = tokColon
    else: discard
  tokSeq
