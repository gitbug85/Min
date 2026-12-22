# TODO
 - X Make .gitingore files stuff just one at root
 - rename rsPath to path
 - remove the rsFunctionName sort of convention (codegen/std_lib.rs)

# Broad

I find both Nim and Rust to have features I like but some downsides.
I will start from very basic syntax and the build the language from there.
The language will at first transpile to Nim then compile to binary but eventually I will switch to immediate LLVM compilation.

Things I like from different programming languages that I want to implement:
- Nim: Small join paths operator
- Python: Small constructors
- Ruby: Small current instance references
- Rust: Borrow checker
- Nim: Indentation-based syntax
- Rust: Explicit mutability

Unique things I want to implement:
- Small operators
- Left Operand Wins: Whatever operand type is on the left is the output of the operation

# Small Ideas
echo "echo" # stdout (without newline)
quit "quit" # stderr then end process (with newline)
complain "complain" # stderr (with newline)
mimic "mimic" # stderr (without newline)
say "say" # stdout (with newline)
ask("ask") # stdin

bail "message" # Returns error for result type
return "" # Returns ok for result type

$ converts to native string
# converts to native integer

# Specific Ideas
Flexible Type: Type can change bits ie i32 -> i64

|               | **Fixed Type** | **Flexible Type** |
| ------------- | -------------- | ----------------- |
| **Immutable** | `x = 5`        | `flex x = 5`      |
| **Mutable**   | `mut x = 5`    | `mutflex x = 5`   |

&: immutable & inflexable reference
&mut: reference

mut hello = "Yello"
mut world = "world!"
hello = "H" + hello[1..]
mut greeting = hello + " " + world
echo greeting

\# Denotes number
| Name | Operator |
|---|---|
| Addition |+|
| Subtraction |-|
| Multiplication |*|
| Division |/|
| Modulo |%|
| Exponentiation |^|
| Equal To |==|
| Not Equal To |!=|
| Greater Than |>|
| Greater Than or Equal To |>=|
| Less Than |<|
| Less Than or Equal To |<=|
| Logical AND |&|
| Logical OR |\||
| Logical NOT |!|
| Bitwise AND |and|
| Bitwise OR |or|
| Bitwise XOR |xor|
| Bitwise NOT |not|
| Left Shift |shl|
| Right Shift |shr|
| Assignment |=|
| Addition Assignment |+=|
| Subtraction Assignment |-=|
| Multiplication Assignment |*=|
| Division Assignment |/=|
| Modulo Assignment |%=|
| Increment |++|
| Decrement |--|
| Push |<<|
| Pop |>>|
| Range |\[#..#\]|
| Index |\[#\]|
| Index Assignment |\[#\] =|
| Dereference |@|
| Address Of |<-|

Path -> '~/path'
String -> "string"
Regex -> \`regex\`

Current instance -> s.member
Turn to min string -> $string

\#\#\
Multiline comments\
\#\#

To add:
arr (Rust array)
seq (Nim sequence)

proc getThree: int #{CDecl, NoMangle} = 

exampleExample = case("string"): str
    of "string":
        return "string1"

-> (in)

{"key1", "val1"; "key2", "val2"}

Put into some sort of resources file:
https://regexr.com/
