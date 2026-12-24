// Signatures of the Rust standard library (src/std/*.rs) as seen from min code.
// A function's min name is its symbol without the "rs" or "nim" prefix and with a
// lowercase first letter: rsStrConcat -> strConcat.

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Ty {
    Void,
    Str,
    I8,
    I16,
    U8,  // unsigned, only 8 and 16 bit need telling apart: they are extended to 32 bits
    U16, // by the C abi, zero instead of sign extended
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
    StdFn {
        name,
        symbol,
        params,
        ret,
    }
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

const NIM_STRING: &[StdFn] = &[
    f("lStrip", "lStrip", &[Str], Str),
    f("rStrip", "rStrip", &[Str], Str),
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

// Nim std functions (src/std/nimPath.nim) are exported with C names the same way
const NIM_PATH: &[StdFn] = &[
    f("joinPath", "nimJoinPath", &[Str, Str], Str),
    f("parentDir", "nimParentDir", &[Str], Str),
    f("basename", "nimBasename", &[Str], Str),
    f("stem", "nimStem", &[Str], Str),
    f("ext", "nimExt", &[Str], Str),
];

// Integer casts (src/std/integerCasting.rs): no prefix, so name and symbol are the same
const INTEGER_CASTING: &[StdFn] = &[
    f("i8Asi16", "i8Asi16", &[I8], I16),
    f("i8Asi32", "i8Asi32", &[I8], I32),
    f("i8Asi64", "i8Asi64", &[I8], I64),
    f("i8Asu8", "i8Asu8", &[I8], U8),
    f("i8Asu16", "i8Asu16", &[I8], U16),
    f("i8Asu32", "i8Asu32", &[I8], I32),
    f("i8Asu64", "i8Asu64", &[I8], I64),
    f("i16Asi8", "i16Asi8", &[I16], I8),
    f("i16Asi32", "i16Asi32", &[I16], I32),
    f("i16Asi64", "i16Asi64", &[I16], I64),
    f("i16Asu8", "i16Asu8", &[I16], U8),
    f("i16Asu16", "i16Asu16", &[I16], U16),
    f("i16Asu32", "i16Asu32", &[I16], I32),
    f("i16Asu64", "i16Asu64", &[I16], I64),
    f("i32Asi8", "i32Asi8", &[I32], I8),
    f("i32Asi16", "i32Asi16", &[I32], I16),
    f("i32Asi64", "i32Asi64", &[I32], I64),
    f("i32Asu8", "i32Asu8", &[I32], U8),
    f("i32Asu16", "i32Asu16", &[I32], U16),
    f("i32Asu32", "i32Asu32", &[I32], I32),
    f("i32Asu64", "i32Asu64", &[I32], I64),
    f("i64Asi8", "i64Asi8", &[I64], I8),
    f("i64Asi16", "i64Asi16", &[I64], I16),
    f("i64Asi32", "i64Asi32", &[I64], I32),
    f("i64Asu8", "i64Asu8", &[I64], U8),
    f("i64Asu16", "i64Asu16", &[I64], U16),
    f("i64Asu32", "i64Asu32", &[I64], I32),
    f("i64Asu64", "i64Asu64", &[I64], I64),
    f("u8Asi8", "u8Asi8", &[U8], I8),
    f("u8Asi16", "u8Asi16", &[U8], I16),
    f("u8Asi32", "u8Asi32", &[U8], I32),
    f("u8Asi64", "u8Asi64", &[U8], I64),
    f("u8Asu16", "u8Asu16", &[U8], U16),
    f("u8Asu32", "u8Asu32", &[U8], I32),
    f("u8Asu64", "u8Asu64", &[U8], I64),
    f("u16Asi8", "u16Asi8", &[U16], I8),
    f("u16Asi16", "u16Asi16", &[U16], I16),
    f("u16Asi32", "u16Asi32", &[U16], I32),
    f("u16Asi64", "u16Asi64", &[U16], I64),
    f("u16Asu8", "u16Asu8", &[U16], U8),
    f("u16Asu32", "u16Asu32", &[U16], I32),
    f("u16Asu64", "u16Asu64", &[U16], I64),
    f("u32Asi8", "u32Asi8", &[I32], I8),
    f("u32Asi16", "u32Asi16", &[I32], I16),
    f("u32Asi32", "u32Asi32", &[I32], I32),
    f("u32Asi64", "u32Asi64", &[I32], I64),
    f("u32Asu8", "u32Asu8", &[I32], U8),
    f("u32Asu16", "u32Asu16", &[I32], U16),
    f("u32Asu64", "u32Asu64", &[I32], I64),
    f("u64Asi8", "u64Asi8", &[I64], I8),
    f("u64Asi16", "u64Asi16", &[I64], I16),
    f("u64Asi32", "u64Asi32", &[I64], I32),
    f("u64Asi64", "u64Asi64", &[I64], I64),
    f("u64Asu8", "u64Asu8", &[I64], U8),
    f("u64Asu16", "u64Asu16", &[I64], U16),
    f("u64Asu32", "u64Asu32", &[I64], I32),
];

// use `rsstd.io` -> the functions of io.rs
pub fn module(path: &str) -> Option<&'static [StdFn]> {
    match path {
        "rsstd.io" => Some(IO),
        "rsstd.string" => Some(STRING),
        "nimstd.string" => Some(NIM_STRING),
        "rsstd.math" => Some(MATH),
        "rsstd.ansiColors" => Some(ANSI_COLORS),
        "rsstd.path" => Some(PATH),
        "rsstd.integerCasting" => Some(INTEGER_CASTING),
        "nimstd.path" => Some(NIM_PATH),
        _ => None,
    }
}
