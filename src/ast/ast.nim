import std/[strutils, json]
import ../tokenizer/tokenizer

type
  Parser* = ref object
    toks: seq[Tok]
    pos: int
    procDepth: int # how many procedures the parser is inside of, return is only valid in one

  Node* = ref object of RootObj # ref object of RootObj to enable inheritance
    name*: string

  Identifier* = ref object of Node
    identifier*: string

  Assignment* = ref object of Node
    mutable*: bool
    castable*: bool
    identifier*: string
    value*: Node

  String* = ref object of Node
    literal*: string
    dynamic*: bool

  Integer* = ref object of Node
    literal*: int
    bits*: string

  Float* = ref object of Node
    literal*: float
    bits*: string

  FnCall* = ref object of Node
    identifier*: string
    arguments*: seq[Node]

  If* = ref object of Node
    condition*: Node
    body*: seq[Node]

  Parameter* = ref object of Node
    identifier*: string
    ty*: string

  Return* = ref object of Node
    value*: Node

  Procedure* = ref object of Node
    identifier*: string
    parameters*: seq[Node] # Parameter nodes
    returnTy*: string
    body*: seq[Node]

  BinaryOperation* = ref object of Node
    operator*: TokTy
    lOperand*: Node
    rOperand*: Node

  Use* = ref object of Node
    path*: string # use `rsstd.io`

  UnaryOperation* = ref object of Node
    operator*: TokTy
    operand*: Node

# Constructors

proc newIdentifier*(identifier: string): Identifier =
  Identifier(name: "IDENTIFIER", identifier: identifier)

proc newAssignment*(identifier: string, value: Node, mutable = false, castable = false): Assignment =
  Assignment(name: "ASSIGNMENT", identifier: identifier, value: value, mutable: mutable, castable: castable)

proc newString*(literal: string, dynamic = false): String =
  String(name: "STRING", literal: literal, dynamic: dynamic)

proc newInteger*(literal: int, bits = "32"): Integer =
  Integer(name: "INTEGER", literal: literal, bits: bits)

proc newFloat*(literal: float, bits = "64"): Float =
  Float(name: "FLOAT", literal: literal, bits: bits)

proc newFnCall*(identifier: string, arguments: seq[Node]): FnCall =
  FnCall(name: "FN_CALL", identifier: identifier, arguments: arguments)

proc newIf*(condition: Node, body: seq[Node]): If =
  If(name: "IF", condition: condition, body: body)

proc newParameter*(identifier: string, ty: string): Parameter =
  Parameter(name: "PARAMETER", identifier: identifier, ty: ty)

proc newReturn*(value: Node): Return =
  Return(name: "RETURN", value: value)

proc newProcedure*(identifier: string, parameters: seq[Node], returnTy: string, body: seq[Node]): Procedure =
  Procedure(name: "PROCEDURE", identifier: identifier, parameters: parameters, returnTy: returnTy, body: body)

proc newBinaryOperation*(operator: TokTy, lOperand, rOperand: Node): BinaryOperation =
  BinaryOperation(name: "BINARY_OPERATION", operator: operator, lOperand: lOperand, rOperand: rOperand)

proc newUse*(path: string): Use =
  Use(name: "USE", path: path)

proc newUnaryOperation*(operator: TokTy, operand: Node): UnaryOperation =
  UnaryOperation(name: "UNARY_OPERATION", operator: operator, operand: operand)

# Helper functions

proc atEnd(self: Parser): bool =
  self.pos >= self.toks.len

proc current(self: Parser): Tok =
  if self.atEnd():
    return Tok(literal: "", ty: TokTy.tokNone)
  self.toks[self.pos]

proc next(self: Parser): Tok =
  if self.pos + 1 >= self.toks.len:
    return Tok(literal: "", ty: TokTy.tokNone)
  self.toks[self.pos + 1]

proc advance(self: Parser) =
  inc self.pos

proc atLineEnd(self: Parser): bool =
  self.atEnd() or self.current().ty == TokTy.tokNewline

proc fail(tok: Tok, msg: string) =
  raise newException(ValueError, msg & " (line " & $(tok.ln + 1) & ")")

proc expect(self: Parser, ty: TokTy): Tok =
  let cur = self.current()
  if self.atEnd() or cur.ty != ty:
    fail(cur, "Expected '" & $ty & "', got '" & (if self.atEnd(): "end of file" else: $cur.ty) & "'")
  self.advance()
  return cur

# Skips newlines (and the tabs after the last one) and returns the indent of the
# line that follows. Leaves the parser on the first token of that line.
proc skipNewlines(self: Parser): int =
  while not self.atEnd():
    case self.current().ty
    of TokTy.tokNewline:
      result = 0
      self.advance()
    of TokTy.tokTab:
      inc result
      self.advance()
    else:
      break

# Operator precedence, 0 means "not a binary operator"
proc precedence(ty: TokTy): int =
  case ty
  of TokTy.tokOr: 1
  of TokTy.tokAnd: 2
  of TokTy.tokEq, TokTy.tokNeq: 3
  of TokTy.tokGt, TokTy.tokGte, TokTy.tokLt, TokTy.tokLte: 4
  of TokTy.tokBitOr: 5
  of TokTy.tokBitXor: 6
  of TokTy.tokBitAnd: 7
  of TokTy.tokShl, TokTy.tokShr: 8
  of TokTy.tokConcat: 9
  of TokTy.tokAdd, TokTy.tokSub: 10
  of TokTy.tokMul, TokTy.tokDiv, TokTy.tokMod: 11
  of TokTy.tokPow: 12
  else: 0

# Parsing

proc parseExpression(self: Parser, minPrec = 1): Node

proc parseArguments(self: Parser, untilRParen: bool): seq[Node] =
  # Arguments are separated by commas
  if untilRParen:
    if self.current().ty == TokTy.tokRParen:
      return
  elif self.atLineEnd():
    return

  result.add(self.parseExpression())
  while not self.atEnd() and self.current().ty == TokTy.tokComma:
    self.advance()
    result.add(self.parseExpression())

# Parses '(' arguments ')' for the identifier that was already consumed
proc parseParenCall(self: Parser, ident: Tok): Node =
  if self.current().ty != TokTy.tokLParen:
    fail(self.current(), "Expected '(' after function '" & ident.literal & "'")
  self.advance()
  let arguments = self.parseArguments(true)
  discard self.expect(TokTy.tokRParen)
  return newFnCall(ident.literal, arguments)

proc parsePrimary(self: Parser): Node =
  let cur = self.current()

  if self.atEnd():
    fail(cur, "Unexpected end of file while parsing expression")

  case cur.ty
  of TokTy.tokInt:
    self.advance()
    return newInteger(parseInt(cur.literal))
  of TokTy.tokFlo:
    self.advance()
    return newFloat(parseFloat(cur.literal))
  of TokTy.tokString:
    self.advance()
    return newString(cur.literal)
  of TokTy.tokIdent:
    self.advance()
    # A call inside an expression or argument always needs parenthesis
    if self.current().ty == TokTy.tokLParen:
      return self.parseParenCall(cur)
    return newIdentifier(cur.literal)
  of TokTy.tokLParen:
    self.advance()
    result = self.parseExpression()
    discard self.expect(TokTy.tokRParen)
  of TokTy.tokSub, TokTy.tokNot, TokTy.tokBitNot, TokTy.tokDeref, TokTy.tokAddressOf:
    self.advance()
    return newUnaryOperation(cur.ty, self.parsePrimary())
  else:
    fail(cur, "Did not expect '" & $cur.ty & "' when parsing expression")

# Precedence climbing, all binary operators are left associative
proc parseExpression(self: Parser, minPrec = 1): Node =
  result = self.parsePrimary()

  while not self.atEnd():
    let op = self.current()
    let prec = precedence(op.ty)
    if prec == 0 or prec < minPrec:
      break
    self.advance()
    let rhs = self.parseExpression(prec + 1)
    result = newBinaryOperation(op.ty, result, rhs)

proc parseAssignment(self: Parser, mutable, castable: bool): Node =
  let ident = self.expect(TokTy.tokIdent)
  discard self.expect(TokTy.tokAssign)
  let value = self.parseExpression()
  return newAssignment(ident.literal, value, mutable, castable)

# Only these functions can be called without parenthesis around the arguments
const parenlessFns = ["say", "echo", "quit"]

proc parseFnCall(self: Parser): Node =
  let ident = self.expect(TokTy.tokIdent)

  if ident.literal in parenlessFns:
    # say "hi", x
    return newFnCall(ident.literal, self.parseArguments(false))

  # print(x, "hi")
  if self.current().ty != TokTy.tokLParen:
    fail(self.current(), "Expected '(' after function '" & ident.literal &
      "', only " & parenlessFns.join(", ") & " can be called without parenthesis")
  return self.parseParenCall(ident)

proc parseStatement(self: Parser, indent: int): Node

# Parses every following line indented deeper than `indent` as the block's body
proc parseBlock(self: Parser, indent: int): seq[Node] =
  while not self.atEnd():
    let start = self.pos
    let lineIndent = self.skipNewlines()
    if self.atEnd() or lineIndent <= indent:
      self.pos = start
      break
    result.add(self.parseStatement(lineIndent))

proc parseIf(self: Parser, indent: int): Node =
  discard self.expect(TokTy.tokIf)
  let condition = self.parseExpression()
  discard self.expect(TokTy.tokColon) # if x == 3:
  let body = self.parseBlock(indent)
  return newIf(condition, body)

# The ": i32" after a name, returns the type's name ("i32")
proc parseTypeHint(self: Parser): string =
  discard self.expect(TokTy.tokColon)

  let cur = self.current()
  if self.atEnd() or cur.ty notin {TokTy.tokInt8Ty, TokTy.tokInt16Ty, TokTy.tokInt32Ty, TokTy.tokInt64Ty}:
    fail(cur, "Expected a type, got '" & (if self.atEnd(): "end of file" else: $cur.ty) & "'")
  self.advance()
  return cur.literal

proc parseParameter(self: Parser): Node =
  let ident = self.expect(TokTy.tokIdent).literal
  return newParameter(ident, self.parseTypeHint())

proc parseParameters(self: Parser): seq[Node] =
  discard self.expect(TokTy.tokLParen)

  while not self.atEnd() and self.current().ty != TokTy.tokRParen:
    result.add(self.parseParameter())

    if self.current().ty != TokTy.tokComma:
      break
    self.advance()

  discard self.expect(TokTy.tokRParen)

proc parseProcedure(self: Parser, indent: int): Node =
  discard self.expect(TokTy.tokPrc)
  let ident_tok =  self.expect(TokTy.tokIdent)
  let params = self.parseParameters()
  let return_ty = self.parseTypeHint()
  discard self.expect(TokTy.tokAssign)
  inc self.procDepth
  let body: seq[Node] = self.parseBlock(indent)
  dec self.procDepth

  # A procedure has to end with a return, which stays in its body like any other statement
  if body.len == 0 or not (body[^1] of Return):
    fail(ident_tok, "Procedure '" & ident_tok.literal & "' must end with a return statement")

  return newProcedure(ident_tok.literal, params, return_ty, body)

proc parseStatement(self: Parser, indent: int): Node =
  let cur = self.current()

  case cur.ty
  of TokTy.tokMut:
    self.advance()
    result = self.parseAssignment(true, false)
  of TokTy.tokCast:
    self.advance()
    result = self.parseAssignment(false, true)
  of TokTy.tokMutCast:
    self.advance()
    result = self.parseAssignment(true, true)
  of TokTy.tokIdent:
    if self.next().ty == TokTy.tokAssign:
      result = self.parseAssignment(false, false)
    else:
      result = self.parseFnCall()
  of TokTy.tokReturn:
    if self.procDepth == 0:
      fail(cur, "return can only be used inside a procedure")
    self.advance()
    result = newReturn(self.parseExpression())
  of TokTy.tokUse:
    self.advance()
    result = newUse(self.expect(TokTy.tokPath).literal)
  of TokTy.tokIf:
    return self.parseIf(indent) # Consumes its own body
  of TokTy.tokPrc:
    return self.parseProcedure(indent) # Also consumes its own body
  else:
    fail(cur, "Unexpected token: " & $cur.ty)

  if not self.atLineEnd():
    fail(self.current(), "Expected end of line, got '" & $self.current().ty & "'")

proc genAst*(toks: seq[Tok]): seq[Node] =
  # The tokenizer can leave empty identifiers behind where spaces were
  var cleaned: seq[Tok] = @[]
  for tok in toks:
    if tok.ty == TokTy.tokIdent and tok.literal == "":
      continue
    cleaned.add(tok)

  let parser = Parser(toks: cleaned, pos: 0)

  while not parser.atEnd():
    let indent = parser.skipNewlines()
    if parser.atEnd():
      break
    result.add(parser.parseStatement(indent))

# JSON, handed to the Rust codegen. Every node carries its name as "kind"

proc toJson*(node: Node): JsonNode =
  if node of Assignment:
    let n = Assignment(node)
    result = %*{"identifier": n.identifier, "mutable": n.mutable,
                "castable": n.castable, "value": toJson(n.value)}
  elif node of Identifier:
    result = %*{"identifier": Identifier(node).identifier}
  elif node of String:
    let n = String(node)
    result = %*{"literal": n.literal, "dynamic": n.dynamic}
  elif node of Integer:
    let n = Integer(node)
    result = %*{"literal": n.literal, "bits": n.bits}
  elif node of Float:
    let n = Float(node)
    result = %*{"literal": n.literal, "bits": n.bits}
  elif node of FnCall:
    let n = FnCall(node)
    var arguments = newJArray()
    for arg in n.arguments:
      arguments.add(toJson(arg))
    result = %*{"identifier": n.identifier, "arguments": arguments}
  elif node of If:
    let n = If(node)
    var body = newJArray()
    for child in n.body:
      body.add(toJson(child))
    result = %*{"condition": toJson(n.condition), "body": body}
  elif node of BinaryOperation:
    let n = BinaryOperation(node)
    result = %*{"operator": $n.operator, "lOperand": toJson(n.lOperand),
                "rOperand": toJson(n.rOperand)}
  elif node of Parameter:
    let n = Parameter(node)
    result = %*{"identifier": n.identifier, "ty": n.ty}
  elif node of Procedure:
    let n = Procedure(node)
    var parameters = newJArray()
    for parameter in n.parameters:
      parameters.add(toJson(parameter))
    var body = newJArray()
    for child in n.body:
      body.add(toJson(child))
    result = %*{"identifier": n.identifier, "parameters": parameters,
                "returnTy": n.returnTy, "body": body}
  elif node of Return:
    result = %*{"value": toJson(Return(node).value)}
  elif node of Use:
    result = %*{"path": Use(node).path}
  elif node of UnaryOperation:
    let n = UnaryOperation(node)
    result = %*{"operator": $n.operator, "operand": toJson(n.operand)}
  else:
    result = newJObject()

  result["kind"] = %node.name

proc toJson*(nodes: seq[Node]): JsonNode =
  result = newJArray()
  for node in nodes:
    result.add(toJson(node))
