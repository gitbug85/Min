# Min

Programming language which transpiles to Nim. I'm making it with the goal of simplifying operators.

### Install
Download the latest release. Put the folder where you want it. Then run ```install.sh```.\
You now should be able to transpile .min files with the command ```min t ./file.min```

### Example
```
# Get standard libraries
util math
util string
util io
util rsPath

# Get Nim module
use multiply

# Get arguments
l_operand = strToi32(arg(1))
operator = arg(2)
r_operand = strToi32(arg(3))

# Print
if strEq(operator, "+"):
    say i32ToStr(add(l_operand, r_operand))
if strEq(operator, "-"):
    say i32ToStr(sub(l_operand, r_operand))
if strEq(operator, "x"):
    say i32ToStr(mult(l_operand, r_operand))

```

Resources:
https://github.com/rust-lang/rust/blob/main/compiler/rustc_lexer/src/lib.rs
https://github.com/nim-lang/Nim/blob/devel/compiler/lexer.nim
https://createlang.rs/01_calculator/basic_llvm.html <- Bruh why couldn't I have found something like this earlier
https://godbolt.org/