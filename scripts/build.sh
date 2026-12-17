nim c -d:danger -o:./bin/min ./src/min.nim
nim c -d:danger -o:./bin/min_old ./'src_old'/min.nim
./bin/min_old c ./src/debug_printing/debug_printing.min
cp ./src/debug_printing/debug_printing ./bin/debug_printing
rm ./src/debug_printing/debug_printing
