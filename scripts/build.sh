nim c -d:danger -o:./bin/min ./src/min.nim
nim c -d:danger -o:./bin/min_old ./'src_old'/min.nim
./bin/min_old c ./src/debug_printing/ok_or_error.min
cp ./src/debug_printing/ok_or_error ./bin/ok_or_error
rm ./src/debug_printing/ok_or_error

./bin/min_old c ./src/debug_printing/print_token_data.min
cp ./src/debug_printing/print_token_data ./bin/print_token_data
rm ./src/debug_printing/print_token_data

./bin/min_old c ./src/debug_printing/print_ast_node.min
cp ./src/debug_printing/print_ast_node ./bin/print_ast_node
rm ./src/debug_printing/print_ast_node
