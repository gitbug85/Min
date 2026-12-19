nim c -d:danger -o:./bin/min ./src/min.nim

if ! dpkg -s llvm-20-dev &>/dev/null; then
    sudo apt install -y llvm-20-dev
    sudo apt install -y libpolly-20-dev
fi

export LLVM_SYS_201_PREFIX=/usr/lib/llvm-20

cargo build --release --manifest-path ./src/codegen/Cargo.toml
cp ./src/codegen/target/release/codegen ./bin/
