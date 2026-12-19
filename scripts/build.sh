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

# The Nim part of the standard library, with C names so codegen can call it
nim c --app:staticlib --noMain --mm:arc -d:danger -d:useMalloc --hints:off -o:./bin/nim_std.a ./src/std/nimPath.nim

# Debug printing programs written in min, compiled with the compiler built above.
# Each src/debug_printing/<name>.min ends up as bin/<name>
for source in ./src/debug_printing/*.min; do
    name="$(basename "$source" .min)"
    ./bin/min c o "$source" > /dev/null || { echo "Failed to compile $source"; exit 1; }
    mv "./src/debug_printing/$name" "./bin/$name"
done
