# Compile the main binary
nim c -d:danger -o:./bin/min ./src/min.nim

# Install LLVM and deps
if ! dpkg -s llvm-20-dev &>/dev/null; then
    sudo apt install -y llvm-20-dev
    sudo apt install -y libpolly-20-dev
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

MIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../bin" && pwd)"

# Delete unnecessary files and directories
rm -rf \
    "$MIN_DIR/src" \
    "$MIN_DIR/tests" \
    "$MIN_DIR/.git" \
    "$MIN_DIR/.github" \
    "$MIN_DIR/bootstrap"

rm -f \
    "$MIN_DIR/PLAN.md" \
    "$MIN_DIR/README.md" \
    "$MIN_DIR/.gitignore" \
    "$MIN_DIR/.gitattributes"
