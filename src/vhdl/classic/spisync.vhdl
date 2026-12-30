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

-- Synchronizes and turns into numbered frames, bi-directional comms
-- on a SPI line.
-- Assumes we are SPI slave. That is to say: when we write, we may have
-- to buffer, as the master may reset the Chip Select line.

entity spisync is
  port (
    -- SPI interface.
    i_spi_clk               : in  std_logic;
    i_spi_mosi              : in  std_logic;
    o_spi_miso              : out std_logic;
    i_spi_select            : in  std_logic;

    -- Internal clock.
    i_int_clk               : in  std_logic;

    -- Internal interface wrt SPI reading.
    i_int_read_request      : in  std_logic;
    o_int_read_ready        : out std_logic;
    o_int_read_frameindex   : out std_logic_vector(31 downto 0);
    o_int_read_datalength   : out std_logic_vector(19 downto 0);
    o_int_read_datatype     : out std_logic_vector(19 downto 0);
    o_int_read_byteindex    : out std_logic_vector(19 downto 0);
    o_int_read_byte         : out std_logic_vector(7 downto 0);
    o_int_read_finish       : out std_logic;

    -- Internal interface wrt SPI writing.
    -- Protocol is:
    --
    --    spisync ++ user logic
    --
    --            <- i_int_write_request
    --            -> o_int_write_ready, o_int_write_frameindex
    --    (
    --            <- i_int_write_frameindex, i_int_write_datalength,
    --               i_int_write_datatype, i_int_write_byte
    --               wait 1 cycle
    --          0 <- i_int_write_byte
    --               wait for
    --            -> o_int_write_byte_done
    --    )*
    i_int_write_request     : in  std_logic;
    o_int_write_ready       : out std_logic;
    o_int_write_frameindex  : out std_logic_vector(31 downto 0);
    i_int_write_frameindex  : in  std_logic_vector(31 downto 0);
    i_int_write_datalength  : out std_logic_vector(19 downto 0);
    i_int_write_datatype    : out std_logic_vector(19 downto 0);
    i_int_write_byte        : in  std_logic_vector(7 downto 0);
    o_int_write_byte_done   : out std_logic_vector;
    i_int_write_finish      : in  std_logic_vector
  );
end entity spisync;

architecture rtl of spisync is

  -- For reading bits off the SPI.
  type spistate_t is (
    SPISTATE_UNKNOWN,
    SPISTATE_PREAMBLE,
    SPISTATE_HEADER_TYPE,
    SPISTATE_HEADER_LENGTH,
    SPISTATE_DATA,
    SPISTATE_FINISH
  );

  signal s_spi_state        : spistate_t;
  signal s_spi_buffer       : std_logic_vector(23 downto 0);
  signal s_spi_bufindex     : unsigned(5 downto 0);
  signal s_spi_framecounter : unsigned(31 downto 0) := (others => '0');

  signal s_spi_datatype     : unsigned(3 downto 0);
  signal s_spi_datalength   : unsigned(19 downto 0);
  signal s_spi_databyte     : unsigned(7 downto 0);
  signal s_spi_bytesread    : unsigned(19 downto 0);

  signal s_spi_frameindex   : unsigned(31 downto 0);
  signal s_int_byteindex    : unsigned(19 downto 0);
  signal s_int_byteset      : std_logic;
  signal s_int_byte         : std_logic_vector(7 downto 0);

begin
  process(i_spi_clk, i_int_clk)

  procedure process_spi
  is
  begin
    case s_spi_state is
      when SPISTATE_UNKNOWN =>
        if (i_spi_mosi /= '0') then
          s_spi_state <= SPISTATE_PREAMBLE;
          s_spi_buffer(0) <= i_spi_mosi;
          s_spi_bufindex <= b"000001";
        end if;
      when SPISTATE_PREAMBLE =>
        if (s_spi_bufindex = 24) then
          if (s_spi_buffer = x"000000") then
            s_spi_state <= SPISTATE_UNKNOWN;
          elsif (s_spi_buffer = x"aa55af") then
            s_spi_buffer(0) <= i_spi_mosi;
            s_spi_bufindex <= b"000001";
            s_spi_state <= SPISTATE_HEADER_TYPE;
          else
            s_spi_buffer(23 downto 1) <= s_spi_buffer(22 downto 0);
            s_spi_buffer(0) <= '0';
            s_spi_bufindex <= s_spi_bufindex - 1;
          end if;
        else
          s_spi_buffer(to_integer(s_spi_bufindex)) <= i_spi_mosi;
          s_spi_bufindex <= s_spi_bufindex + 1;
        end if;
      when SPISTATE_HEADER_TYPE =>
        if (s_spi_bufindex = 4) then
          s_spi_datatype <= unsigned(s_spi_buffer(3 downto 0));
          s_spi_buffer(0) <= i_spi_mosi;
          s_spi_bufindex <= b"000001";
          s_spi_state <= SPISTATE_HEADER_LENGTH;
        else 
          s_spi_buffer(to_integer(s_spi_bufindex)) <= i_spi_mosi;
          s_spi_bufindex <= s_spi_bufindex + 1;
        end if;
      when SPISTATE_HEADER_LENGTH =>
        if (s_spi_bufindex = 20) then
          s_spi_datalength <= unsigned(s_spi_buffer(19 downto 0));
          s_spi_buffer(0) <= i_spi_mosi;
          s_spi_bufindex <= b"000001";
          s_spi_frameindex <= s_spi_framecounter;
          s_spi_framecounter <= s_spi_framecounter + 1;
          s_int_byteindex <= x"00000";
          s_spi_state <= SPISTATE_DATA;
        else 
          s_spi_buffer(to_integer(s_spi_bufindex)) <= i_spi_mosi;
          s_spi_bufindex <= s_spi_bufindex + 1;
        end if;
      when SPISTATE_DATA =>
        if (s_spi_bufindex = 8) then
          s_int_byte <= s_spi_buffer(7 downto 0);
          s_spi_buffer(0) <= i_spi_mosi;
          s_spi_bufindex <= b"000001";
          s_int_byteindex <= s_int_byteindex + 1;
          s_int_byteset <= '1';
        else 
          s_int_byteset <= '0';
          s_spi_buffer(to_integer(s_spi_bufindex)) <= i_spi_mosi;
          s_spi_bufindex <= s_spi_bufindex + 1;
        end if;
      when SPISTATE_FINISH =>
        null;
    end case;
  end procedure;

  procedure process_internal
  is
  begin
    if (s_spi_state = SPISTATE_DATA) then
      if (s_int_byteset = '1') then
        o_int_read_framestart <= '1';
        o_int_read_frameindex <= std_logic_vector(s_spi_frameindex);
        o_int_read_datalength <= std_logic_vector(s_spi_datalength);
        o_int_read_datatype <= std_logic_vector(s_spi_datatype);
        o_int_read_byteindex <= std_logic_vector(s_int_byteindex);
        o_int_read_byte <= s_int_byte;
      end if;
    else
      o_int_read_framestart <= '0';
    end if;
  end procedure;

  begin
    if (rising_edge(i_spi_clk) and i_spi_select = '0') then
      process_spi;
    end if;
    if rising_edge(i_int_clk) then
      process_internal;
    end if;
  end process;

end architecture rtl;
