// Signatures of the Rust standard library (src/std/*.rs) as seen from min code.
// A function's min name is its symbol without the "rs" prefix and with a
// lowercase first letter: rsStrConcat -> strConcat.

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Ty {
    Void,
    Str,
    I32,
    I64, // usize
    Bool,
}

#[derive(Clone, Copy, Debug)]
pub struct StdFn {
    pub name: &'static str,
    pub symbol: &'static str,
    pub params: &'static [Ty],
    pub ret: Ty,
}

const fn f(name: &'static str, symbol: &'static str, params: &'static [Ty], ret: Ty) -> StdFn {
    StdFn { name, symbol, params, ret }
}

use Ty::*;

const IO: &[StdFn] = &[
    f("say", "rsSay", &[Str], Void),
    f("argCount", "rsArgCount", &[], I64),
    f("arg", "rsArg", &[I64], Str),
];

const STRING: &[StdFn] = &[
    f("strLen", "rsStrLen", &[Str], I64),
    f("strEq", "rsStrEq", &[Str, Str], Bool),
    f("strDup", "rsStrDup", &[Str], Str),
    f("strFree", "rsStrFree", &[Str], Void),
    f("strConcat", "rsStrConcat", &[Str, Str], Str),
    f("i32ToStr", "rsi32ToStr", &[I32], Str),
];

const MATH: &[StdFn] = &[
    f("add", "rsAdd", &[I32, I32], I32),
    f("sub", "rsSub", &[I32, I32], I32),
    f("mult", "rsMult", &[I32, I32], I32),
    f("intDiv", "rsIntDiv", &[I32, I32], I32),
    f("strToi32", "rsStrToi32", &[Str], I32),
];

const ANSI_COLORS: &[StdFn] = &[
    f("colorRed", "rsColorRed", &[Str], Str),
    f("colorGreen", "rsColorGreen", &[Str], Str),
    f("colorBlue", "rsColorBlue", &[Str], Str),
    f("colorYellow", "rsColorYellow", &[Str], Str),
    f("colorBrightYellow", "rsColorBrightYellow", &[Str], Str),
    f("colorReset", "rsColorReset", &[Str], Str),
];

const PATH: &[StdFn] = &[
    f("isFile", "rsIsFile", &[Str], Bool),
    f("isDir", "rsIsDir", &[Str], Bool),
    f("hasExtOf", "rsHasExtOf", &[Str, Str], Bool),
];

// use `std.io` -> the functions of io.rs
pub fn module(path: &str) -> Option<&'static [StdFn]> {
    match path {
        "std.io" => Some(IO),
        "std.string" => Some(STRING),
        "std.math" => Some(MATH),
        "std.ansiColors" => Some(ANSI_COLORS),
        "std.path" => Some(PATH),
        _ => None,
    }
}
