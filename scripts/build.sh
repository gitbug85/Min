nim c -d:danger -o:./bin/min ./src/min.nim

if ! dpkg -s llvm-20-dev &>/dev/null; then
    sudo apt install -y llvm-20-dev
    sudo apt install -y libpolly-20-dev
fi

export LLVM_SYS_201_PREFIX=/usr/lib/llvm-20

cargo build --release --manifest-path ./src/codegen/Cargo.toml
cp ./src/codegen/target/release/codegen ./bin/

# Standard library: every src/std/*.rs module in one static library
rustc --edition 2021 --crate-type staticlib --crate-name min_std -C opt-level=3 ./src/std/lib.rs -o ./bin/std.a
