// Integer casts between every pair of integer types, exported with C names.
// Used as: use `rsstd.integerCasting`
//
// Unlike the other std functions these have no "rs" prefix, so the name written in
// min code is the symbol itself: i64Asi32(x). Casts follow Rust's `as`: going narrower
// truncates, going wider sign extends (signed source) or zero extends (unsigned source).
// Remember to keep the table in src/codegen/src/std_lib.rs in step with this list.

macro_rules! cast {
    ($name:ident, $from:ty, $to:ty) => {
        #[unsafe(no_mangle)]
        pub extern "C" fn $name(value: $from) -> $to {
            value as $to
        }
    };
}

cast!(i8Asi16, i8, i16);
cast!(i8Asi32, i8, i32);
cast!(i8Asi64, i8, i64);
cast!(i8Asu8, i8, u8);
cast!(i8Asu16, i8, u16);
cast!(i8Asu32, i8, u32);
cast!(i8Asu64, i8, u64);

cast!(i16Asi8, i16, i8);
cast!(i16Asi32, i16, i32);
cast!(i16Asi64, i16, i64);
cast!(i16Asu8, i16, u8);
cast!(i16Asu16, i16, u16);
cast!(i16Asu32, i16, u32);
cast!(i16Asu64, i16, u64);

cast!(i32Asi8, i32, i8);
cast!(i32Asi16, i32, i16);
cast!(i32Asi64, i32, i64);
cast!(i32Asu8, i32, u8);
cast!(i32Asu16, i32, u16);
cast!(i32Asu32, i32, u32);
cast!(i32Asu64, i32, u64);

cast!(i64Asi8, i64, i8);
cast!(i64Asi16, i64, i16);
cast!(i64Asi32, i64, i32);
cast!(i64Asu8, i64, u8);
cast!(i64Asu16, i64, u16);
cast!(i64Asu32, i64, u32);
cast!(i64Asu64, i64, u64);

cast!(u8Asi8, u8, i8);
cast!(u8Asi16, u8, i16);
cast!(u8Asi32, u8, i32);
cast!(u8Asi64, u8, i64);
cast!(u8Asu16, u8, u16);
cast!(u8Asu32, u8, u32);
cast!(u8Asu64, u8, u64);

cast!(u16Asi8, u16, i8);
cast!(u16Asi16, u16, i16);
cast!(u16Asi32, u16, i32);
cast!(u16Asi64, u16, i64);
cast!(u16Asu8, u16, u8);
cast!(u16Asu32, u16, u32);
cast!(u16Asu64, u16, u64);

cast!(u32Asi8, u32, i8);
cast!(u32Asi16, u32, i16);
cast!(u32Asi32, u32, i32);
cast!(u32Asi64, u32, i64);
cast!(u32Asu8, u32, u8);
cast!(u32Asu16, u32, u16);
cast!(u32Asu64, u32, u64);

cast!(u64Asi8, u64, i8);
cast!(u64Asi16, u64, i16);
cast!(u64Asi32, u64, i32);
cast!(u64Asi64, u64, i64);
cast!(u64Asu8, u64, u8);
cast!(u64Asu16, u64, u16);
cast!(u64Asu32, u64, u32);
