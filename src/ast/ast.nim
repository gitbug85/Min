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

proc expect(self: Parser, kind: string): Tok =
  let nextToken = self.toks[self.pos + 1]

  if nextToken.kind == kind:
    self.pos+=1
    return nextToken

  raise newException(ValueError,
    "Expected '" & kind & "', got '" & nextToken.kind & "'"
  )

# Functions for parsing tokens

proc parseStatement(self: Parser): Node =
  var cur = self.current()

  case cur.kind
  of "MUTABLE":
    self.pos+=1
    self.parseAssignment("mut")
  of "FLEX":
    self.pos+=1
    self.parseAssignment("flex")
  of "MUTFLEX":
    self.pos+=1
    self.parseAssignment("mutflex")
  of "IDENT":
    self.parseAssignment("")
  of "UTILITY":
    var next = self.expect("IDENT")
    self.pos+=1
    return newOutside("util", next.value)
  of "USE":
    var next = self.expect("IDENT")
    self.pos+=1
    return newOutside("use", next.value)
  of "IMPORT":
    var next = self.expect("IDENT")
    self.pos+=1
    return newOutside("imp", next.value)

  else:
    raise newException(
      ValueError,
      "Unexpected token: " & cur.kind
    )

proc genAst*(toks: seq[Tok]): seq[Node] =
    var body: seq[Node] = @[]
    while true:
        body.add(self.parseStatement())
        let nextToken = self.next()

        if nextToken.kind == "EOF":
        break
        var indents = self.skipNewlines()
    return body