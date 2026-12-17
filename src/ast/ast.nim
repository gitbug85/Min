import ../tokenizer/tokenizer

type
    Parser* = ref object
        toks: seq[Token]
        pos: int

    Node* = ref object of RootObj # ref object of RootObj to enable inheritance
        name: string

    Assignment* = ref object of Node
        mutable: bool
        castable: bool
        identifier: string
        value: Node

    String* = ref object of Node
        literal: string
        dynamic: bool

    Integer* = ref object of Node
        literal: int
        bits: string

    FnCall* = ref object of Node
        identifier: string
        arguments: Node

# Helper functions

proc current(self: Parser): Tok =
  self.toks[self.pos]

proc next(self: Parser): Tok =
  self.toks[self.pos + 1]

proc expect(self: Parser, ty: TokTy): Tok =
  let nextToken = self.toks[self.pos + 1]

  if nextToken.kind == kind:
    self.pos+=1
    return nextToken

  raise newException(ValueError,
    "Expected '" & kind & "', got '" & nextToken.kind & "'"
  )

proc parseStatement(self: Parser) =
  echo self.pos

proc genAst*(toks: seq[Tok]): seq[Node] =
  var parser = Parser(toks: toks, pos: 0)
  var body: seq[Node] = @[]
  let token_count = toks.len

  while parser.pos < token_count:
    body.add(parseStatement())
    var indents = self.skipNewlines()
  return body
