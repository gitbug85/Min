# Min

Programming language which takes inspiration from features I like from both Rust and Nim.

### Install
Download the latest release. Put the folder where you want it. Then run ```install.sh```\
You now should be able to compile .min files with the command ```min c ./file.min```\
If you want to print in debug mode use ```min c -d ./file.min```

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
 - https://github.com/rust-lang/rust/blob/main/compiler/rustc_lexer/src/lib.rs
 - https://github.com/nim-lang/Nim/blob/devel/compiler/lexer.nim
 - https://createlang.rs/01_calculator/basic_llvm.html
 - https://godbolt.org