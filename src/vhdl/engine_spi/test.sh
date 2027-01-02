#!/bin/sh

set -e

TESTDIR=/tmp/spisync
rm -rf $TESTDIR
mkdir -p $TESTDIR

./gen_spi_data.pl > input.vhdl

cp spi_master_tb_template.vhdl spi_master_tb.vhdl

sed -e "/--INPUT_REPLACE/ {" -e "r input.vhdl" -e "d" -e "}" -i spi_master_tb.vhdl

#ghdl -i --std=08 spisync.vhdl gpeg_engine.vhdl engine.vhdl spi_master_tb.vhdl
#ghdl -m spi_master_tb

ghdl -a --std=08 spisync.vhdl gpeg_engine.vhdl engine.vhdl spi_master_tb.vhdl && \
#ghdl -a --std=08 spi_master_tb.vhdl engine.vhdl && \
ghdl -e --std=08 spi_master_tb && \
ghdl -r --std=08 spi_master_tb --fst=$TESTDIR/test.fst --vcd=$TESTDIR/test.vcd >> $TESTDIR/test.log 2>&1

