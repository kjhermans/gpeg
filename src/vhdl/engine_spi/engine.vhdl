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

  signal o_read_request_0 : std_logic := '0';
  signal i_read_ready_0   : std_logic;

  signal o_clk_0          : std_logic := '0';
  signal o_rst_0          : std_logic := '1';
  signal o_start_0        : std_logic := '0';
  signal i_done_0         : std_logic;
  signal i_err_0          : std_logic;
  signal i_errcode_0      : std_logic_vector(3 downto 0);
  signal i_endcode_0      : std_logic_vector(23 downto 0);
  signal o_instr_len_0    : unsigned(19 downto 0) := (others => '0');
  signal o_instr_max_0    : unsigned(31 downto 0) := (others => '0');
  signal i_instr_adr_0    : std_logic_vector(19 downto 0);
  signal i_instr_rq_0     : std_logic;
  signal o_instr_rd_0     : std_logic;
  signal i_instr_rs_0     : std_logic;
  signal o_instr_data_0   : std_logic_vector(127 downto 0) := (others => '0');
  signal o_input_blk_0    : unsigned(3 downto 0) := (others => '0');
  signal o_input_len_0    : unsigned(19 downto 0) := (others => '0');
  signal i_input_adr_0    : std_logic_vector(19 downto 0);
  signal i_input_rq_0     : std_logic;
  signal o_input_rd_0     : std_logic;
  signal i_input_rs_0     : std_logic;
  signal o_input_data_0   : std_logic_vector(63 downto 0) := (others => '0');

  type bytecode_array_t is array (0 to 32767) of std_logic_vector(31 downto 0);
  signal s_bytecode0    : bytecode_array_t;
  --signal s_bytecode1    : bytecode_array_t;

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
      i_clk        => o_clk_0,
      i_rst        => o_rst_0,
      i_start      => o_start_0,
      o_done       => i_done_0,
      o_err        => i_err_0,
      o_errcode    => i_errcode_0,
      o_endcode    => i_endcode_0,
      i_instr_len  => o_instr_len_0,
      i_instr_max  => o_instr_max_0,
      i_input_len  => o_input_len_0,
      o_instr_adr  => i_instr_adr_0,
      o_instr_rq   => i_instr_rq_0,
      i_instr_rd   => o_instr_rd_0,
      i_instr_data => o_instr_data_0,
      o_instr_rs   => i_instr_rs_0,
      o_input_adr  => i_input_adr_0,
      o_input_rq   => i_input_rq_0,
      i_input_rd   => o_input_rd_0,
      i_input_data => o_input_data_0,
      o_input_rs   => i_input_rs_0
    );

  spi0: entity work.spisync
    port map
    (
      i_int_clk          => o_clk_0,
      i_int_read_request => o_read_request_0,
      o_int_read_ready   => i_read_ready_0
    );

end architecture rtl;
