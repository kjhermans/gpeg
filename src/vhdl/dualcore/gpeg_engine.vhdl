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

entity gpeg_engine is
  generic (
    STACK_DEPTH        : natural := 256;
    BYTECODE_ADDR_W    : natural := 20;
    INPUT_ADDR_W       : natural := 20
  );
  port (
    i_clk              : in  std_logic;
    i_rst              : in  std_logic;

    -- Control -----------------------------------------------------------------
    i_start            : in  std_logic;
    o_done             : out std_logic;
    o_err              : out std_logic;
    o_errcode          : out std_logic_vector(3 downto 0);
    o_endcode          : out std_logic_vector(23 downto 0);

    -- Configuration (sampled at i_start) --------------------------------------
    i_instr_len        : in  unsigned(BYTECODE_ADDR_W-1 downto 0);
    i_instr_max        : in  unsigned(31 downto 0);
    i_input_len        : in  unsigned(INPUT_ADDR_W-1 downto 0);

    -- Bytecode memory (32‑bit, byte‑addressed) --------------------------------
    o_instr_adr        : out std_logic_vector(BYTECODE_ADDR_W-1 downto 0);
    o_instr_rq         : out std_logic;
    i_instr_rd         : in  std_logic;
    o_instr_rs         : out std_logic;
    i_instr_data       : in  std_logic_vector(127 downto 0);

    -- Input memory (8‑bit, byte‑addressed) ------------------------------------
    o_input_adr        : out std_logic_vector(INPUT_ADDR_W-1 downto 0);
    o_input_rq         : out std_logic;
    i_input_rd         : in  std_logic;
    o_input_rs         : out std_logic;
    i_input_data       : in  std_logic_vector(63 downto 0)
  );
end entity gpeg_engine;

architecture rtl of gpeg_engine is

  constant OPCODE_END             : unsigned(3 downto 0) := b"0000";
  constant OPCODE_RANGE           : unsigned(3 downto 0) := b"0001";
  constant OPCODE_CALL            : unsigned(3 downto 0) := b"0011";
  constant OPCODE_RET             : unsigned(3 downto 0) := b"0100";
  constant OPCODE_CATCH           : unsigned(3 downto 0) := b"0101";
  constant OPCODE_COMMIT          : unsigned(3 downto 0) := b"0110";
  constant OPCODE_BACKCOMMIT      : unsigned(3 downto 0) := b"0111";
  constant OPCODE_PARTIALCOMMIT   : unsigned(3 downto 0) := b"1000";
  constant OPCODE_FAIL            : unsigned(3 downto 0) := b"1001";
  constant OPCODE_FAILTWICE       : unsigned(3 downto 0) := b"1010";
  constant OPCODE_OPENCAPTURE     : unsigned(3 downto 0) := b"1100";
  constant OPCODE_CLOSECAPTURE    : unsigned(3 downto 0) := b"1101";
  constant OPCODE_COUNTER         : unsigned(3 downto 0) := b"1110";
  constant OPCODE_CONDJUMP        : unsigned(3 downto 0) := b"1111";

  constant ERR_NONE               : unsigned(3 downto 0) := x"0";
  constant ERR_OVERFLOW           : unsigned(3 downto 0) := x"1";
  constant ERR_NOMATCH            : unsigned(3 downto 0) := x"2";
  constant ERR_BYTECODE           : unsigned(3 downto 0) := x"3";
  constant ERR_NINSTR             : unsigned(3 downto 0) := x"4";
  constant ERR_STATE              : unsigned(3 downto 0) := x"5";
  constant ERR_OPCODE             : unsigned(3 downto 0) := x"6";

  type state_t is (
    STATE_IDLE,
    STATE_END,
    STATE_INSTR_FETCH,
    STATE_INSTR_WAIT,
    STATE_INPUT_FETCH,
    STATE_INPUT_WAIT,
    STATE_OPCODE,
    STATE_FAIL,
    STATE_FAILTWICE,
    STATE_RET,
    STATE_COMMIT,
    STATE_PARTIALCOMMIT,
    STATE_BACKCOMMIT
  );

  signal s_state                : state_t;
  signal s_instr_off            : unsigned(19 downto 0);
  signal s_instr_len            : unsigned(19 downto 0);
  signal s_instr_cnt            : unsigned(31 downto 0);
  signal s_instr_max            : unsigned(31 downto 0);
  signal s_instrcache_off       : unsigned(19 downto 0);
  signal s_instrcache           : unsigned(127 downto 0); -- 4 instr cache
  signal s_input_off            : unsigned(19 downto 0);
  signal s_input_len            : unsigned(19 downto 0);
  signal s_inputcache_off       : unsigned(19 downto 0);
  signal s_inputcache           : unsigned(63 downto 0); -- 8 bytes cache

  constant STYPE_CATCH : unsigned(3 downto 0) := x"6";
  constant STYPE_CALL  : unsigned(3 downto 0) := x"9";

  -- Stack related definitions
  type stack_elt_t is record
    stype          : unsigned(3 downto 0);
    instr_off      : unsigned(19 downto 0);
    input_off      : unsigned(19 downto 0);
  end record;

  type stack_array_t is array (0 to STACK_DEPTH-1) of stack_elt_t;

  signal s_stack_ptr    : unsigned(7 downto 0) := (others => '0');
  signal s_stack_mem    : stack_array_t;

begin

  -- There is only one process.
  process
    (i_clk)

  -- This procedure is unnecessary for production
  procedure debug_state
  is
    variable v_instr : unsigned(31 downto 0);
    variable v_opcode : unsigned(3 downto 0);
    variable v_byte : unsigned(7 downto 0);
  begin
    case unsigned(s_input_off(2 downto 0)) is
      when b"000" => v_byte := unsigned(s_inputcache(63 downto 56));
      when b"001" => v_byte := unsigned(s_inputcache(55 downto 48));
      when b"010" => v_byte := unsigned(s_inputcache(47 downto 40));
      when b"011" => v_byte := unsigned(s_inputcache(39 downto 32));
      when b"100" => v_byte := unsigned(s_inputcache(31 downto 24));
      when b"101" => v_byte := unsigned(s_inputcache(23 downto 16));
      when b"110" => v_byte := unsigned(s_inputcache(15 downto 8));
      when b"111" => v_byte := unsigned(s_inputcache(7 downto 0));
      when others => null;
    end case;
    case s_instr_off(1 downto 0) is
      when b"00" => v_instr := unsigned(s_instrcache(31 downto 0));
      when b"01" => v_instr := unsigned(s_instrcache(63 downto 32));
      when b"10" => v_instr := unsigned(s_instrcache(95 downto 64));
      when b"11" => v_instr := unsigned(s_instrcache(127 downto 96));
      when others => null;
    end case;
    v_opcode := v_instr(31 downto 28);
    report
      integer'image(to_integer(s_instr_cnt))
      & ": instr=" & integer'image(to_integer(s_instr_off))
      & " opcode=" & integer'image(to_integer(v_opcode))
      & " inpoff=" & integer'image(to_integer(s_input_off))
      & " byte=" & integer'image(to_integer(v_byte))
      ;
  end procedure;

  procedure handle_state_instr_fetch
    (v_instr_off : unsigned(19 downto 0))
  is
    variable v_address : unsigned(19 downto 0);
  begin
    v_address(19 downto 2) := v_instr_off(19 downto 2);
    v_address(1 downto 0) := b"00";
    o_instr_adr <= std_logic_vector(v_address);
    s_instrcache_off <= v_address;
    o_instr_rq <= '1';
    s_state <= STATE_INSTR_WAIT;
  end procedure;

  -- You may not assume that setting s_instr_off works.
  -- You must call this procedure at the end of handling an instruction.
  procedure set_instr_off
    (v_instr_off :unsigned(19 downto 0))
  is
  begin
    if (v_instr_off > s_instr_len) then
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_OVERFLOW);
      s_state <= STATE_END;
    else
      s_instr_off <= v_instr_off;
      if (unsigned(v_instr_off(19 downto 2))
            /= unsigned(s_instrcache_off(19 downto 2)))
      then
        -- s_state <= STATE_INSTR_FETCH;
        handle_state_instr_fetch(v_instr_off);
      else
        s_instr_cnt <= s_instr_cnt + 1;
        s_state <= STATE_OPCODE;
        if (s_instr_max /= 0 and s_instr_cnt = s_instr_max) then
          o_err <= '1';
          o_errcode <= std_logic_vector(ERR_NINSTR);
          s_state <= STATE_END;
        end if;
      end if;
    end if;
  end procedure;

  procedure handle_opcode_end
    (v_instr :unsigned(31 downto 0))
  is
  begin
    s_instr_cnt <= s_instr_cnt + 1;
    o_endcode <= std_logic_vector(v_instr(23 downto 0));
    s_state <= STATE_END;
  end procedure;

  procedure handle_state_fail
  is
    variable v_stack_elt : stack_elt_t;
  begin
    report "FAIL";
    if (s_stack_ptr = 0) then
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_NOMATCH);
      s_state <= STATE_END;
    else
      v_stack_elt := s_stack_mem(to_integer(s_stack_ptr - 1));
      s_stack_ptr <= s_stack_ptr - 1;
      if (v_stack_elt.stype = STYPE_CATCH) then
        s_input_off <= v_stack_elt.input_off;
        set_instr_off(v_stack_elt.instr_off);
      end if;
    end if;
  end procedure;

  procedure handle_opcode_fail
  is
  begin
    s_state <= STATE_FAIL;
    handle_state_fail;
  end procedure;

  procedure handle_state_failtwice
  is
    variable v_stack_elt : stack_elt_t;
  begin
    if (s_stack_ptr = 0) then
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_NOMATCH);
      s_state <= STATE_END;
    else
      v_stack_elt := s_stack_mem(to_integer(s_stack_ptr - 1));
      s_stack_ptr <= s_stack_ptr - 1;
      if (v_stack_elt.stype = STYPE_CATCH) then
        s_state <= STATE_FAIL;
      end if;
    end if;
  end procedure;

  procedure handle_opcode_failtwice
  is
  begin
    s_state <= STATE_FAILTWICE;
    handle_state_failtwice;
  end procedure;

  procedure handle_state_input_fetch
  is
    variable v_address : unsigned(19 downto 0);
  begin
    v_address(19 downto 3) := s_input_off(19 downto 3);
    v_address(2 downto 0) := b"000";
    o_input_adr <= std_logic_vector(v_address);
    s_inputcache_off <= v_address;
    o_input_rq <= '1';
    s_state <= STATE_INPUT_WAIT;
  end procedure;

  procedure handle_opcode_range
    (v_instr : unsigned(31 downto 0))
  is
    variable v_from : unsigned(7 downto 0);
    variable v_until : unsigned(7 downto 0);
    variable v_byte : unsigned(7 downto 0);
  begin
    v_from := unsigned(v_instr(15 downto 8));
    v_until := unsigned(v_instr(7 downto 0));
    if (s_input_off >= s_input_len) then            -- overflow never matches
      s_state <= STATE_FAIL;
      handle_state_fail;
    elsif (v_from = 0 and v_until = 255) then       -- 'any' always matches
      s_input_off <= s_input_off + 1;
      set_instr_off(s_instr_off + 1);
    elsif (unsigned(s_input_off(19 downto 3))
            /= unsigned(s_inputcache_off(19 downto 3)))
    then                                            -- still to fetch input
      --s_state <= STATE_INPUT_FETCH;
      handle_state_input_fetch;
    else                                            -- do the match
      case unsigned(s_input_off(2 downto 0)) is
        when b"000" => v_byte := unsigned(s_inputcache(63 downto 56));
        when b"001" => v_byte := unsigned(s_inputcache(55 downto 48));
        when b"010" => v_byte := unsigned(s_inputcache(47 downto 40));
        when b"011" => v_byte := unsigned(s_inputcache(39 downto 32));
        when b"100" => v_byte := unsigned(s_inputcache(31 downto 24));
        when b"101" => v_byte := unsigned(s_inputcache(23 downto 16));
        when b"110" => v_byte := unsigned(s_inputcache(15 downto 8));
        when b"111" => v_byte := unsigned(s_inputcache(7 downto 0));
        when others => null;
      end case;
      if (v_from <= v_byte and v_byte <= v_until) then
        s_input_off <= s_input_off + 1;
        set_instr_off(s_instr_off + 1);
      else
        s_state <= STATE_FAIL;
        handle_state_fail;
      end if;
    end if;
  end procedure;

  procedure handle_opcode_call
    (v_instr :unsigned(31 downto 0))
  is
    variable v_stack_elt : stack_elt_t;
  begin
    if s_stack_ptr >= STACK_DEPTH then
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_OVERFLOW);
      s_state <= STATE_END;
    else
      v_stack_elt := (
        STYPE_CALL,
        s_instr_off + 1,
        X"00000"
      );
      s_stack_mem(to_integer(s_stack_ptr)) <= v_stack_elt;
      s_stack_ptr <= s_stack_ptr + 1;
      set_instr_off(v_instr(19 downto 0));
    end if;
  end procedure;

  procedure handle_state_ret
  is
    variable v_stack_elt : stack_elt_t;
  begin
    if (s_stack_ptr = 0) then
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_BYTECODE);
      s_state <= STATE_END;
    else
      v_stack_elt := s_stack_mem(to_integer(s_stack_ptr - 1));
      s_stack_ptr <= s_stack_ptr - 1;
      if (v_stack_elt.stype = STYPE_CALL) then
        set_instr_off(v_stack_elt.instr_off);
      end if;
    end if;
  end procedure;

  procedure handle_opcode_ret
  is
  begin
    s_state <= STATE_RET;
    handle_state_ret;
  end procedure;

  procedure handle_opcode_catch
    (v_instr :unsigned(31 downto 0))
  is
    variable v_stack_elt : stack_elt_t;
  begin
    if s_stack_ptr >= STACK_DEPTH then
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_OVERFLOW);
      s_state <= STATE_END;
    else
      v_stack_elt := (
        STYPE_CATCH,
        v_instr(19 downto 0),
        s_input_off
      );
      s_stack_mem(to_integer(s_stack_ptr)) <= v_stack_elt;
      s_stack_ptr <= s_stack_ptr + 1;
      set_instr_off(s_instr_off + 1);
    end if;
  end procedure;

  procedure handle_state_commit
  is
    variable v_stack_elt : stack_elt_t;
  begin
    if (s_stack_ptr = 0) then
      report "COMMIT: Stack empty.";
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_BYTECODE);
      s_state <= STATE_END;
    else
      v_stack_elt := s_stack_mem(to_integer(s_stack_ptr - 1));
      s_stack_ptr <= s_stack_ptr - 1;
      if (v_stack_elt.stype = STYPE_CATCH) then
        set_instr_off(s_instr_off);
      end if;
    end if;
  end procedure;

  procedure handle_opcode_commit
    (v_instr :unsigned(31 downto 0))
  is
    variable v_stack_elt : stack_elt_t;
  begin
    if (s_stack_ptr = 0) then
      report "COMMIT: Stack empty.";
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_BYTECODE);
      s_state <= STATE_END;
    else
      v_stack_elt := s_stack_mem(to_integer(s_stack_ptr - 1));
      s_stack_ptr <= s_stack_ptr - 1;
      if (v_stack_elt.stype = STYPE_CATCH) then
        set_instr_off(v_instr(19 downto 0));
      else
        s_state <= STATE_COMMIT;
        s_instr_off <= v_instr(19 downto 0);
      end if;
    end if;
  end procedure;

  procedure handle_state_partialcommit
  is
  begin
    if (s_stack_ptr = 0) then
      report "PARTIALCOMMIT: Stack empty.";
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_BYTECODE);
      s_state <= STATE_END;
    else
      if (s_stack_mem(to_integer(s_stack_ptr - 1)).stype = STYPE_CATCH) then
        s_stack_mem(to_integer(s_stack_ptr - 1)).input_off <= s_input_off;
        set_instr_off(s_instr_off);
      else
        s_stack_ptr <= s_stack_ptr - 1;
      end if;
    end if;
  end procedure;

  -- Opcode partialcommit is optimized because it's assumed
  -- that it will find the relevant CATCH stackframe on top
  -- of the stack, and when it does it can swim right through.
  -- It is optimized because it is assumed to be come by
  -- quite frequently.
  procedure handle_opcode_partialcommit
    (v_instr :unsigned(31 downto 0))
  is
  begin
    if (s_stack_ptr = 0) then
      report "PARTIALCOMMIT: Stack empty.";
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_BYTECODE);
      s_state <= STATE_END;
    else
      if (s_stack_mem(to_integer(s_stack_ptr - 1)).stype = STYPE_CATCH) then
        s_stack_mem(to_integer(s_stack_ptr - 1)).input_off <= s_input_off;
        set_instr_off(v_instr(19 downto 0));
      else
        s_stack_ptr <= s_stack_ptr - 1;
        s_instr_off <= v_instr(19 downto 0);
        s_state <= STATE_PARTIALCOMMIT;
      end if;
    end if;
  end procedure;

  -- backcommit pops the highest CATCH element,
  -- assumes its input position (restoring it),
  -- and jumps to the instruction's pointer.
  procedure handle_state_backcommit
  is
    variable v_stack_elt : stack_elt_t;
  begin
    if (s_stack_ptr = 0) then
      report "BACKCOMMIT: Stack empty.";
      o_err <= '1';
      o_errcode <= std_logic_vector(ERR_BYTECODE);
      s_state <= STATE_END;
    else
      v_stack_elt := s_stack_mem(to_integer(s_stack_ptr - 1));
      s_stack_ptr <= s_stack_ptr - 1;
      if (v_stack_elt.stype = STYPE_CATCH) then
        s_input_off <= v_stack_elt.input_off;
        set_instr_off(s_instr_off);
      end if;
    end if;
  end procedure;

  -- unlike partialcommit and commit, this instruction
  -- isn't optimized (yet). It is assumed that it's rare.
  procedure handle_opcode_backcommit
    (v_instr :unsigned(31 downto 0))
  is
  begin
    s_instr_off <= v_instr(19 downto 0);
    s_state <= STATE_BACKCOMMIT;
  end procedure;

  -- Capture related instructions aren't handled.
  procedure handle_opcode_opencapture
  is
  begin
    set_instr_off(s_instr_off + 1);
  end procedure;

  -- Capture related instructions aren't handled.
  procedure handle_opcode_closecapture
  is
  begin
    set_instr_off(s_instr_off + 1);
  end procedure;

  procedure do_reset
  is
  begin
    s_instr_off <= b"00000000000000000000";
    s_instrcache_off <= b"00000000000000000000";
    s_instr_len <= b"00000000000000000000";
    s_instr_cnt <= x"00000000";
    s_instr_max <= x"00000000";
    s_input_off <= b"00000000000000000000";
    s_inputcache_off <= b"00000000000000000000";
    s_input_len <= b"00000000000000000000";
    s_stack_ptr <= x"00";
    s_state <= STATE_IDLE;
  end procedure;

  procedure handle_opcode_unknown
    (v_opcode :unsigned(3 downto 0))
  is
  begin
    report "opcode unknown" severity note;
    o_done <= '1';
    o_err <= '1';
    o_errcode <= std_logic_vector(ERR_OPCODE);
    do_reset;
  end procedure;

  procedure switch_opcode
    (v_opcode :unsigned(3 downto 0); v_instr :unsigned(31 downto 0))
  is
  begin
    debug_state; --remove
    case v_opcode is
      when OPCODE_END =>
        handle_opcode_end(v_instr);
      when OPCODE_RANGE =>
        handle_opcode_range(v_instr);
      when OPCODE_CALL =>
        handle_opcode_call(v_instr);
      when OPCODE_RET =>
        handle_opcode_ret;
      when OPCODE_CATCH =>
        handle_opcode_catch(v_instr);
      when OPCODE_COMMIT =>
        handle_opcode_commit(v_instr);
      when OPCODE_PARTIALCOMMIT =>
        handle_opcode_partialcommit(v_instr);
      when OPCODE_BACKCOMMIT =>
        handle_opcode_backcommit(v_instr);
      when OPCODE_OPENCAPTURE =>
        handle_opcode_opencapture;
      when OPCODE_CLOSECAPTURE =>
        handle_opcode_closecapture;
      when OPCODE_FAIL =>
        handle_opcode_fail;
      when OPCODE_FAILTWICE =>
        handle_opcode_failtwice;
      when others =>
        handle_opcode_unknown(v_opcode);
    end case;
  end procedure;

  -- This procedure assumes that the instruction cache is up to date.
  procedure handle_state_opcode
  is
    variable v_instr :unsigned(31 downto 0);
    variable v_opcode :unsigned(3 downto 0);
  begin
    case s_instr_off(1 downto 0) is
      when b"00" => v_instr := unsigned(s_instrcache(31 downto 0));
      when b"01" => v_instr := unsigned(s_instrcache(63 downto 32));
      when b"10" => v_instr := unsigned(s_instrcache(95 downto 64));
      when b"11" => v_instr := unsigned(s_instrcache(127 downto 96));
      when others => null;
    end case;
    v_opcode := unsigned(v_instr(31 downto 28));
    switch_opcode(v_opcode, v_instr);
  end procedure;

  -- When waiting for the memory interface to set i_instr_rd to 1
  -- meaning there's instruction memory to be read.
  procedure handle_state_instr_wait
  is
  begin
    if (i_instr_rd = '1') then
      s_instrcache <= unsigned(i_instr_data(127 downto 0));
      o_instr_rq <= '0';
      o_instr_rs <= '1';
      s_instr_cnt <= s_instr_cnt + 1;
      s_state <= STATE_OPCODE;
      -- optimize by a i_instr_data specific version of handle_state_opcode?
    end if;
  end procedure;

  -- This procedure is specifically a one cycle optimization to use
  -- the memory input buffer instead of the input cache.
  procedure handle_opcode_range_opt
  is
    variable v_instr : unsigned(31 downto 0);
    variable v_from : unsigned(7 downto 0);
    variable v_until : unsigned(7 downto 0);
    variable v_byte : unsigned(7 downto 0);
  begin
    case s_instr_off(1 downto 0) is
      when b"00" => v_instr := unsigned(s_instrcache(31 downto 0));
      when b"01" => v_instr := unsigned(s_instrcache(63 downto 32));
      when b"10" => v_instr := unsigned(s_instrcache(95 downto 64));
      when b"11" => v_instr := unsigned(s_instrcache(127 downto 96));
      when others => null;
    end case;
    v_from := unsigned(v_instr(15 downto 8));
    v_until := unsigned(v_instr(7 downto 0));
    if (s_input_off >= s_input_len) then            -- overflow never matches
      s_state <= STATE_FAIL;
    elsif (v_from = 0 and v_until = 255) then       -- 'any' always matches
      s_input_off <= s_input_off + 1;
      set_instr_off(s_instr_off + 1);
    else                                            -- do the match
      case unsigned(s_input_off(2 downto 0)) is
        when b"000" => v_byte := unsigned(i_input_data(63 downto 56));
        when b"001" => v_byte := unsigned(i_input_data(55 downto 48));
        when b"010" => v_byte := unsigned(i_input_data(47 downto 40));
        when b"011" => v_byte := unsigned(i_input_data(39 downto 32));
        when b"100" => v_byte := unsigned(i_input_data(31 downto 24));
        when b"101" => v_byte := unsigned(i_input_data(23 downto 16));
        when b"110" => v_byte := unsigned(i_input_data(15 downto 8));
        when b"111" => v_byte := unsigned(i_input_data(7 downto 0));
        when others => null;
      end case;
      if (v_from <= v_byte and v_byte <= v_until) then
        s_input_off <= s_input_off + 1;
        set_instr_off(s_instr_off + 1);
      else
        s_state <= STATE_FAIL;
        handle_state_fail;
      end if;
    end if;
  end procedure;

  -- When waiting for the memory interface to set i_input_rd to 1
  -- meaning there's input data to be read.
  procedure handle_state_input_wait
  is
  begin
    if (i_input_rd = '1') then
      s_inputcache <= unsigned(i_input_data(63 downto 0));
      o_input_rq <= '0';
      o_input_rs <= '1';
      s_state <= STATE_OPCODE;
      -- potentially call handle_opcode_range here as an optimization?
      handle_opcode_range_opt;
    end if;
  end procedure;

  procedure handle_state_unknown
  is
  begin
    o_done <= '1';
    o_err <= '1';
    o_errcode <= std_logic_vector(ERR_STATE);
    do_reset;
  end procedure;

  -- Main switch
  procedure switch_state
  is
  begin
    case s_state is
      when STATE_IDLE =>
        if (i_start = '1') then
          s_instr_off <= b"00000000000000000000";
          s_instrcache_off <= b"00000000000000000000";
          s_instr_len <= i_instr_len;
          s_instr_cnt <= x"00000000";
          s_instr_max <= i_instr_max;
          s_input_off <= b"00000000000000000000";
          s_inputcache_off <= b"11111111111111111111";
          s_input_len <= i_input_len;
          s_stack_ptr <= x"00";
          s_state <= STATE_INSTR_FETCH;
        end if;
      when STATE_END =>
        o_done <= '1';
        s_state <= STATE_IDLE;
      when STATE_INSTR_FETCH =>
        handle_state_instr_fetch(s_instr_off);
      when STATE_INSTR_WAIT =>
        handle_state_instr_wait;
      when STATE_INPUT_FETCH =>
        handle_state_input_fetch;
      when STATE_INPUT_WAIT =>
        handle_state_input_wait;
      when STATE_OPCODE =>
        handle_state_opcode;
      when STATE_RET =>
        handle_state_ret;
      when STATE_COMMIT =>
        handle_state_commit;
      when STATE_PARTIALCOMMIT =>
        handle_state_partialcommit;
      when STATE_BACKCOMMIT =>
        handle_state_backcommit;
      when STATE_FAIL =>
        handle_state_fail;
      when STATE_FAILTWICE =>
        handle_state_failtwice;
      when others =>
        handle_state_unknown;
    end case;
  end procedure;

  -- Process body
  begin
    if rising_edge(i_clk) then
      if (i_rst = '1') then
        do_reset;
      else
        o_input_rs <= '0';
        o_instr_rs <= '0';
        switch_state;
      end if;
    end if;
  end process;

end architecture rtl;
