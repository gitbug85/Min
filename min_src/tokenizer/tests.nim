import tokenizer

proc printTokens(name: string, toks: seq[Tok]) =
  for tok in toks:
    echo name & ": " & tok.literal & " | " & $tok.ty

var test = """
49
2120
401"""

var toks: seq[Tok] = splitByLines(test)
printTokens("Test 1", toks)

test = """
mut x = 4"""

toks = splitByLines(test)
splitBySpacing(toks)
printTokens("Test 2", toks)

test = """
mut string = "Wow !""""

toks = lex(test)
printTokens("Test 3", toks)

test = """
mut string = "Wow !"
# comment
secondThing = 5

"""

toks = lex(test)
printTokens("Test 4", toks)

test = "0231"

var result = isInt(test)
echo $result

test = "231"

result = isInt(test)
echo $result

test = "231"

result = isFloat(test)
echo $result

test = "231.31"

result = isFloat(test)
echo $result

test = "0231.31"

result = isFloat(test)
echo $result

test = "231.031"

result = isFloat(test)
echo $result

toks = @[Tok(literal: "awesome(test)", col: 4, ln: 4, ty: TokTy.tokNone)]

seperate(toks)
