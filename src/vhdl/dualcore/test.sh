#!/bin/sh

TESTDIR=.

rm -f gpeg_engine_tb.vhdl bytecode.vhdl input.vhdl json.asm json.byc test.log
./gpegc -i json.gpeg --opt-noctr -o json.asm
./gpega -i json.asm -o json.byc
./gpege -v -c json.byc -i data0.json > $TESTDIR/test.log 2>&1
./gpege -v -c json.byc -i data1.json >> $TESTDIR/test.log 2>&1

./embed_vhdl.pl ./json.byc 4 s_bytecode > ./bytecode.vhdl
./embed_vhdl.pl ./data0.json 1 s_input > ./input.vhdl
./embed_vhdl.pl ./data1.json 1 s_input 65536 >> ./input.vhdl
sed -e '0,/s_input_len /{s/s_input_len /s_input_len_0 /}' -i input.vhdl
sed -e '0,/s_input_len /{s/s_input_len /s_input_len_1 /}' -i input.vhdl
cp gpeg_engine_tb_template.vhdl gpeg_engine_tb.vhdl
sed -e "/BYTECODE_REPLACE/ {" -e "r bytecode.vhdl" -e "d" -e "}" -i gpeg_engine_tb.vhdl
sed -e "/INPUT_REPLACE/ {" -e "r input.vhdl" -e "d" -e "}" -i gpeg_engine_tb.vhdl
ghdl -a --std=08 gpeg_engine.vhdl gpeg_engine_tb.vhdl && \
ghdl -e --std=08 gpeg_engine_tb && \
ghdl -r --std=08 gpeg_engine_tb --fst=$TESTDIR/test.fst --vcd=$TESTDIR/test.vcd >> $TESTDIR/test.log 2>&1
