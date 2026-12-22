// Root of the standard library crate, built into bin/std.a by scripts/build.sh.
// Each module here is what a program pulls in with: use `rsrsstd.<module>`
// If a function is added to one of these files, add it to the table in
// src/codegen/src/std_lib.rs too so codegen knows its signature.
#![allow(non_snake_case)]

pub mod ansiColors;
pub mod integerCasting;
pub mod io;
pub mod math;
#[path = "rsPath.rs"]
pub mod path;
pub mod string;
