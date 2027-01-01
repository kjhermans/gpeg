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

entity spi_master_tb is
end entity;

architecture sim of spi_master_tb is

  constant SPI_CLK_PERIOD : time := 50 ns; -- 20Mb SPI line
  constant INT_CLK_PERIOD : time := 8 ns;

  signal o_spi_clk     : std_logic := '0';
  signal o_spi_select  : std_logic := '1';
  signal o_spi_mosi    : std_logic := '0';
  signal i_spi_miso    : std_logic;

  signal o_int_clk     : std_logic := '0';

  type inp_mem_t is array (0 to 131071) of std_logic_vector(7 downto 0);
  signal s_input : inp_mem_t := (others => (others => '0'));
  signal s_input_len : unsigned(16 downto 0);

  signal s_input_byte : unsigned(16 downto 0) := (others => '0');
  signal s_input_bit : unsigned(4 downto 0) := (others => '0');

begin

  o_spi_clk <= not o_spi_clk after SPI_CLK_PERIOD / 2;
  o_int_clk <= not o_int_clk after INT_CLK_PERIOD / 2;

  datafeed: entity work.engine(spi0)
    port map (
      i_spi_clk => o_spi_clk,
      i_spi_mosi => o_spi_mosi,
      o_spi_miso => i_spi_miso,
      i_spi_select => o_spi_select
    );

  process
    (o_spi_clk)
  begin
    if rising_edge(o_spi_clk) then
      o_spi_mosi <= s_input(s_input_byte)(s_input_bit);
      if (s_input_bit = 8) then
        s_input_bit <= unsigned(0);
        s_input_byte <= s_input_byte + 1;
      else
        s_input_bit <= s_input_bit + 1;
      end if;
    end if;
  end process;

  ---------------------------------------------------------------------------
  -- Stimulus
  ---------------------------------------------------------------------------
  process
  begin

    o_spi_select <= '0';

    --INPUT_REPLACE

    wait until s_input_byte > s_input_len;
    report "ALL TESTS COMPLETE" severity note;
    std.env.stop;

  end process;

end architecture sim;
