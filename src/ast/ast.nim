import ../tokenizer/tokenizer

type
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

proc genAst*(toks: seq[Tok]): seq[Node] =
    var nodes: seq[Node] = @[]
    for tok in toks:
        echo "Token of type " & $tok.ty & " is here!"
    return nodes