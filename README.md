# Minc

Programming language which takes inspiration from features I like from both Rust and Nim.

### Install
Download the latest release. Put the folder where you want it. Then run ```install.sh```\
You now should be able to compile .min files with the command ```min c ./file.min```\
If you want to print in debug mode use ```min c --printproc ./file.min```

### Example
```
use `rsstd.io`
use `rsstd.string`
use `rsstd.integerCasting`
use `rsstd.ansiColors`
use `rsstd.math`

count = argCount()

if i64Asi32(count) != 4:
    say strConcat("Wrong number of arguments: ", i32ToStr(count))

l_operand = arg(1)
op = arg(2)
r_operand = arg(3)

equation = strConcat(strConcat(strConcat(colorRed(l_operand), " "), strConcat(colorGreen(op), " ")), strConcat(colorRed(r_operand), colorGreen(" = ")))

mut msg = "<number> <plus or minus> <number>"

if strEq(op, "+"):
    msg = strConcat(equation, colorBlue(i32ToStr(strToi32(l_operand) + strToi32(r_operand))))
if strEq(op, "-"):
    msg = strConcat(equation, colorBlue(i32ToStr(strToi32(l_operand) - strToi32(r_operand))))

say msg
```

Resources:
 - https://github.com/rust-lang/rust/blob/main/compiler/rustc_lexer/src/lib.rs
 - https://github.com/nim-lang/Nim/blob/devel/compiler/lexer.nim
 - https://createlang.rs/01_calculator/basic_llvm.html
 - https://godbolt.org
 - https://textpaint.com/
