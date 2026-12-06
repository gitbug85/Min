import lexer

var test = """
49
2120
401"""

var toks: seq[Tok] = splitByLines(test)

for tok in toks:
  echo "Test 1: " & tok.literal

test = """
mut x = 4"""

toks = splitByLines(test)
splitBySpacing(toks)

for tok in toks:
  echo "Test 2: " & tok.literal

test = """
mut string = "Wow !""""

toks = lex(test)

for tok in toks:
  echo "Test 3: " & tok.literal
