#!/usr/bin/env bash
set -euo pipefail

# Compile the main binary
nim c -d:danger -o:./bin/min ./src/min.nim

# Install LLVM and deps. Each package is checked on its own because a machine
# can have llvm-20-dev (CI runners do) without libpolly-20-dev, which llvm-sys links against
missing=()
for package in llvm-20-dev libpolly-20-dev libzstd-dev zlib1g-dev; do
    dpkg -s "$package" &>/dev/null || missing+=("$package")
done
if [ ${#missing[@]} -gt 0 ]; then
    sudo apt-get update
    sudo apt-get install -y "${missing[@]}"
fi

export LLVM_SYS_201_PREFIX=/usr/lib/llvm-20

# Compile the codegen binary
cargo build --release --manifest-path ./src/codegen/Cargo.toml
cp ./src/codegen/target/release/codegen ./bin/

# Standard library: every src/std/*.rs module in one static library
rustc --edition 2021 --crate-type staticlib --crate-name min_std -C opt-level=3 ./src/std/lib.rs -o ./bin/std.a

# The Nim part of the standard library, with C names so codegen can call it
nim c --app:staticlib --noMain --mm:arc -d:danger -d:useMalloc --hints:off -o:./bin/nim_std.a ./src/std/nimPath.nim

# Compile min files into binaries
./bin/min c ./src/debug_printing/ok_or_error.min
./bin/min c ./src/debug_printing/print_ast_node.min
./bin/min c ./src/debug_printing/print_token_data.min

# Move those binaries into ./bin
cp ./src/debug_printing/ok_or_error ./bin/ok_or_error
cp ./src/debug_printing/print_ast_node ./bin/print_ast_node
cp ./src/debug_printing/print_token_data ./bin/print_token_data
