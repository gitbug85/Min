#!/usr/bin/env bash
# Compiles every tests/*.min that has a matching .expected file and compares its output
cd "$(dirname "$0")"
min="$(pwd)/../bin/min"
work="$(mktemp -d)"
fail=0

for expected in *.expected; do
    name="${expected%.expected}"
    cp "$name.min" "$work/"
    if ! "$min" c o "$work/$name.min" > "$work/$name.log" 2>&1; then
        echo "FAIL $name (did not compile, see below)"; cat "$work/$name.log"; fail=1; continue
    fi
    if diff <("$work/$name") "$expected" > "$work/$name.diff"; then
        echo "ok   $name"
    else
        echo "FAIL $name"; cat "$work/$name.diff"; fail=1
    fi
done

rm -rf "$work"
exit $fail
