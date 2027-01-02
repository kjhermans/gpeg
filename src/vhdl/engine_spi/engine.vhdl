/*

Connects spisync with gpeg_engine

*/

-- This file is part of GPEG, a parsing environment
-- 
-- Copyright (c) 2026, Kees-Jan Hermans <kees.jan.hermans@gmail.com>
-- All rights reserved.
-- 
-- Redistribution and use in source and binary forms, with or without
-- modification, are permitted provided that the following conditions are met:
--     * Redistributions of source code must retain the above copyright
--       notice, this list of conditions and the following disclaimer.
--     * Redistributions in binary form must reproduce the above copyright
--       notice, this list of conditions and the following disclaimer in the
--       documentation and/or other materials provided with the distribution.
--     * Neither the name of the organization nor the
--       names of its contributors may be used to endorse or promote products
--       derived from this software without specific prior written permission.
-- 
-- THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
-- ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
-- WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
-- DISCLAIMED. IN NO EVENT SHALL the copyright holder BE LIABLE FOR ANY
-- DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
-- (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
-- LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
-- ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
-- (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
-- SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity engine is

  port (
    i_clk               : in  std_logic;
    i_rst               : in  std_logic
  );

end entity engine;

architecture rtl of engine is

  -- SPI0 sync interface
  signal o_spi0_clk              : std_logic;
  signal o_spi0_read_request     : std_logic := '0';
  signal i_spi0_read_ready       : std_logic;
  signal i_spi0_read_frameindex  : std_logic_vector(31 downto 0);
  signal i_spi0_read_datalength  : std_logic_vector(19 downto 0);
  signal i_spi0_read_datatype    : std_logic_vector(3 downto 0);
  signal i_spi0_read_byteindex   : std_logic_vector(19 downto 0);
  signal i_spi0_read_byte        : std_logic_vector(7 downto 0);
  signal i_spi0_read_finish      : std_logic;
  signal o_spi0_write_request    : std_logic;
  signal i_spi0_write_ready      : std_logic;
  signal i_spi0_write_frameindex : std_logic_vector(31 downto 0);
  signal o_spi0_write_frameindex : std_logic_vector(31 downto 0);
  signal o_spi0_write_datalength : std_logic_vector(19 downto 0);
  signal o_spi0_write_datatype   : std_logic_vector(3 downto 0);
  signal o_spi0_write_byte       : std_logic_vector(7 downto 0);
  signal i_spi0_write_byte_done  : std_logic;
  signal o_spi0_write_finish     : std_logic;

  -- PEG engine 0 interface
  signal o_peg0_clk          : std_logic := '0';
  signal o_peg0_rst          : std_logic := '1';
  signal o_peg0_start        : std_logic := '0';
  signal i_peg0_done         : std_logic;
  signal i_peg0_err          : std_logic;
  signal i_peg0_errcode      : std_logic_vector(3 downto 0);
  signal i_peg0_endcode      : std_logic_vector(23 downto 0);
  signal o_peg0_instr_len    : unsigned(19 downto 0) := (others => '0');
  signal o_peg0_instr_max    : unsigned(31 downto 0) := (others => '0');
  signal i_peg0_instr_adr    : std_logic_vector(19 downto 0);
  signal i_peg0_instr_rq     : std_logic;
  signal o_peg0_instr_rd     : std_logic;
  signal i_peg0_instr_rs     : std_logic;
  signal o_peg0_instr_data   : std_logic_vector(127 downto 0) := (others => '0');
  signal o_peg0_input_blk    : unsigned(3 downto 0) := (others => '0');
  signal o_peg0_input_len    : unsigned(19 downto 0) := (others => '0');
  signal i_peg0_input_adr    : std_logic_vector(19 downto 0);
  signal i_peg0_input_rq     : std_logic;
  signal o_peg0_input_rd     : std_logic;
  signal i_peg0_input_rs     : std_logic;
  signal o_peg0_input_data   : std_logic_vector(63 downto 0) := (others => '0');

  -- Bytecode memory associated with PEG engines.
  type bytecode_array_t is array (0 to 32767) of std_logic_vector(31 downto 0);
  signal s_bytecode0    : bytecode_array_t;
  --signal s_bytecode1    : bytecode_array_t;

  -- Message input buffers associated with PEG engines.
  type input_array_t is array (0 to 65535) of std_logic_vector(7 downto 0);
  signal s_input0       : input_array_t;
  signal s_input1       : input_array_t;
  signal s_input2       : input_array_t;
  signal s_input3       : input_array_t;
  --signal s_input4       : input_array_t;
  --signal s_input5       : input_array_t;
  --signal s_input6       : input_array_t;
  --signal s_input7       : input_array_t;

begin

  engine0: entity work.gpeg_engine
    port map
    (
      i_clk        => o_peg0_clk,
      i_rst        => o_peg0_rst,
      i_start      => o_peg0_start,
      o_done       => i_peg0_done,
      o_err        => i_peg0_err,
      o_errcode    => i_peg0_errcode,
      o_endcode    => i_peg0_endcode,
      i_instr_len  => o_peg0_instr_len,
      i_instr_max  => o_peg0_instr_max,
      i_input_len  => o_peg0_input_len,
      o_instr_adr  => i_peg0_instr_adr,
      o_instr_rq   => i_peg0_instr_rq,
      i_instr_rd   => o_peg0_instr_rd,
      i_instr_data => o_peg0_instr_data,
      o_instr_rs   => i_peg0_instr_rs,
      o_input_adr  => i_peg0_input_adr,
      o_input_rq   => i_peg0_input_rq,
      i_input_rd   => o_peg0_input_rd,
      i_input_data => o_peg0_input_data,
      o_input_rs   => i_peg0_input_rs
    );

  spi0: entity work.spisync
    port map
    (
      i_int_clk              => o_spi0_clk,
      i_int_read_request     => o_spi0_read_request,
      o_int_read_ready       => i_spi0_read_ready,
      o_int_read_frameindex  => i_spi0_read_frameindex,
      o_int_read_datalength  => i_spi0_read_datalength,
      o_int_read_datatype    => i_spi0_read_datatype,
      o_int_read_byteindex   => i_spi0_read_byteindex,
      o_int_read_byte        => i_spi0_read_byte,
      o_int_read_finish      => i_spi0_read_finish,
      i_int_write_request    => o_spi0_write_request,
      o_int_write_ready      => i_spi0_write_ready,
      o_int_write_frameindex => i_spi0_write_frameindex,
      i_int_write_frameindex => o_spi0_write_frameindex,
      i_int_write_datalength => o_spi0_write_datalength,
      i_int_write_datatype   => o_spi0_write_datatype,
      i_int_write_byte       => o_spi0_write_byte,
      o_int_write_byte_done  => i_spi0_write_byte_done,
      i_int_write_finish     => o_spi0_write_finish
    );

end architecture rtl;
