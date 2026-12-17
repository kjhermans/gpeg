library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity gpeg_engine_tb is
end entity;

architecture sim of gpeg_engine_tb is

  constant CLK_PERIOD : time := 8 ns;

  signal o_clk            : std_logic := '0';

  -- signal o_clk_0          : std_logic := '0';
  signal o_rst_0          : std_logic := '1';
  signal o_start_0        : std_logic := '0';
  signal i_done_0         : std_logic;
  signal i_err_0          : std_logic;
  signal i_errcode_0      : std_logic_vector(3 downto 0);
  signal i_endcode_0      : std_logic_vector(23 downto 0);
  signal o_instr_len_0    : unsigned(19 downto 0) := (others => '0');
  signal o_instr_max_0    : unsigned(31 downto 0) := (others => '0');

  signal o_input_blk_0    : unsigned(3 downto 0) := (others => '0');
  signal o_input_len_0    : unsigned(19 downto 0) := (others => '0');

  signal i_instr_adr_0    : std_logic_vector(19 downto 0);
  signal i_instr_rq_0     : std_logic;
  signal o_instr_rd_0     : std_logic;
  signal i_instr_rs_0     : std_logic;
  signal o_instr_data_0   : std_logic_vector(127 downto 0) := (others => '0');

  signal i_input_adr_0    : std_logic_vector(19 downto 0);
  signal i_input_rq_0     : std_logic;
  signal o_input_rd_0     : std_logic;
  signal i_input_rs_0     : std_logic;
  signal o_input_data_0   : std_logic_vector(63 downto 0) := (others => '0');

  -- signal o_clk_1          : std_logic := '0';
  signal o_rst_1          : std_logic := '1';
  signal o_start_1        : std_logic := '0';
  signal i_done_1         : std_logic;
  signal i_err_1          : std_logic;
  signal i_errcode_1      : std_logic_vector(3 downto 0);
  signal i_endcode_1      : std_logic_vector(23 downto 0);
  signal o_instr_len_1    : unsigned(19 downto 0) := (others => '0');
  signal o_instr_max_1    : unsigned(31 downto 0) := (others => '0');

  signal o_input_blk_1    : unsigned(3 downto 0) := (others => '0');
  signal o_input_len_1    : unsigned(19 downto 0) := (others => '0');

  signal i_instr_adr_1    : std_logic_vector(19 downto 0);
  signal i_instr_rq_1     : std_logic;
  signal o_instr_rd_1     : std_logic;
  signal i_instr_rs_1     : std_logic;
  signal o_instr_data_1   : std_logic_vector(127 downto 0) := (others => '0');

  signal i_input_adr_1    : std_logic_vector(19 downto 0);
  signal i_input_rq_1     : std_logic;
  signal o_input_rd_1     : std_logic;
  signal i_input_rs_1     : std_logic;
  signal o_input_data_1   : std_logic_vector(63 downto 0) := (others => '0');

  ---------------------------------------------------------------------------
  -- Memory arrays (oversized; tests select subsets via o_instr_len)
  ---------------------------------------------------------------------------
  type bytecode_t is array (0 to 262143) of std_logic_vector(31 downto 0);
  signal s_bytecode : bytecode_t := (others => (others => '0'));
  signal s_bytecode_len : unsigned(31 downto 0);

  type input_t is array (0 to 262143) of std_logic_vector(7 downto 0);
  signal s_input : input_t := (others => (others => '0'));
  signal s_input_len_0 : unsigned(31 downto 0);
  signal s_input_len_1 : unsigned(31 downto 0);

begin

  o_clk <= not o_clk after CLK_PERIOD / 2;
  -- o_clk_0 <= not o_clk_0 after CLK_PERIOD / 2;
  -- o_clk_1 <= not o_clk_1 after CLK_PERIOD / 2;

  core_0: entity work.gpeg_engine
    generic map (STACK_DEPTH => 256, BYTECODE_ADDR_W => 20, INPUT_ADDR_W => 20)
    port map (
      -- i_clk        => o_clk_0,
      i_clk        => o_clk,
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

  core_1: entity work.gpeg_engine
    generic map (STACK_DEPTH => 256, BYTECODE_ADDR_W => 20, INPUT_ADDR_W => 20)
    port map (
      -- i_clk        => o_clk_1,
      i_clk        => o_clk,
      i_rst        => o_rst_1,
      i_start      => o_start_1,
      o_done       => i_done_1,
      o_err        => i_err_1,
      o_errcode    => i_errcode_1,
      o_endcode    => i_endcode_1,
      i_instr_len  => o_instr_len_1,
      i_instr_max  => o_instr_max_1,
      i_input_len  => o_input_len_1,
      o_instr_adr  => i_instr_adr_1,
      o_instr_rq   => i_instr_rq_1,
      i_instr_rd   => o_instr_rd_1,
      i_instr_data => o_instr_data_1,
      o_instr_rs   => i_instr_rs_1,
      o_input_adr  => i_input_adr_1,
      o_input_rq   => i_input_rq_1,
      i_input_rd   => o_input_rd_1,
      i_input_data => o_input_data_1,
      o_input_rs   => i_input_rs_1
    );

  -- Bytecode BRAM model (registered output, 1‑cycle latency)
  process(o_clk)
    variable v_bcode_index : unsigned(19 downto 0);
  begin
    if rising_edge(o_clk) then
      if i_instr_rq_0 = '1' and i_instr_rq_1 /= '1' then
        v_bcode_index(19 downto 2) := unsigned(i_instr_adr_0(19 downto 2));
        v_bcode_index(1 downto 0) := b"00";
        if v_bcode_index < s_bytecode_len then
          o_instr_data_0(31 downto 0) <= s_bytecode(to_integer(v_bcode_index));
        else
          o_instr_data_0(31 downto 0) <= x"00000000";
        end if;
        if v_bcode_index + 1 < s_bytecode_len then
          o_instr_data_0(63 downto 32) <= s_bytecode(to_integer(v_bcode_index)+1);
        else
          o_instr_data_0(63 downto 32) <= x"00000000";
        end if;
        if v_bcode_index + 2 < s_bytecode_len then
          o_instr_data_0(95 downto 64) <= s_bytecode(to_integer(v_bcode_index)+2);
        else
          o_instr_data_0(95 downto 64) <= x"00000000";
        end if;
        if v_bcode_index + 3 < s_bytecode_len then
          o_instr_data_0(127 downto 96) <= s_bytecode(to_integer(v_bcode_index)+3);
        else
          o_instr_data_0(127 downto 96) <= x"00000000";
        end if;
        o_instr_rd_0 <= '1';
      elsif elsif i_instr_rq_0 /= '1' and i_instr_rq_1 = '1' then
        v_bcode_index(19 downto 2) := unsigned(i_instr_adr_1(19 downto 2));
        v_bcode_index(1 downto 0) := b"00";
        if v_bcode_index < s_bytecode_len then
          o_instr_data_1(31 downto 0) <= s_bytecode(to_integer(v_bcode_index));
        else
          o_instr_data_1(31 downto 0) <= x"00000000";
        end if;
        if v_bcode_index + 1 < s_bytecode_len then
          o_instr_data_1(63 downto 32) <= s_bytecode(to_integer(v_bcode_index)+1);
        else
          o_instr_data_1(63 downto 32) <= x"00000000";
        end if;
        if v_bcode_index + 2 < s_bytecode_len then
          o_instr_data_1(95 downto 64) <= s_bytecode(to_integer(v_bcode_index)+2);
        else
          o_instr_data_1(95 downto 64) <= x"00000000";
        end if;
        if v_bcode_index + 3 < s_bytecode_len then
          o_instr_data_1(127 downto 96) <= s_bytecode(to_integer(v_bcode_index)+3);
        else
          o_instr_data_1(127 downto 96) <= x"00000000";
        end if;
        o_instr_rd_1 <= '1';
      end if;
      if i_instr_rs_0 = '1' then
        o_instr_rd_0 <= '0';
      end if;
      if i_instr_rs_1 = '1' then
        o_instr_rd_1 <= '0';
      end if;
    end if;
  end process;

  -- Input BRAM model
  process(o_clk)
    variable v_input_index : unsigned(19 downto 0);
  begin
    if rising_edge(o_clk) then
      if i_input_rq_0 = '1' and i_input_rq_1 /= '1' then
        v_input_index := unsigned(i_input_adr_0(19 downto 0));
        if v_input_index < s_input_len_0 then
          o_input_data_0(63 downto 56) <= s_input(to_integer(v_input_index));
        else
          o_input_data_0(63 downto 56) <= b"00000000";
        end if;
        if v_input_index + 1 < s_input_len_0 then
          o_input_data_0(55 downto 48) <= s_input(to_integer(v_input_index + 1));
        else
          o_input_data_0(55 downto 48) <= b"00000000";
        end if;
        if v_input_index + 2 < s_input_len_0 then
          o_input_data_0(47 downto 40) <= s_input(to_integer(v_input_index + 2));
        else
          o_input_data_0(47 downto 40) <= b"00000000";
        end if;
        if v_input_index + 3 < s_input_len_0 then
          o_input_data_0(39 downto 32) <= s_input(to_integer(v_input_index + 3));
        else
          o_input_data_0(39 downto 32) <= b"00000000";
        end if;
        if v_input_index + 4 < s_input_len_0 then
          o_input_data_0(31 downto 24) <= s_input(to_integer(v_input_index + 4));
        else
          o_input_data_0(31 downto 24) <= b"00000000";
        end if;
        if v_input_index + 5 < s_input_len_0 then
          o_input_data_0(23 downto 16) <= s_input(to_integer(v_input_index + 5));
        else
          o_input_data_0(23 downto 16) <= b"00000000";
        end if;
        if v_input_index + 6 < s_input_len_0 then
          o_input_data_0(15 downto 8) <= s_input(to_integer(v_input_index + 6));
        else
          o_input_data_0(15 downto 8) <= b"00000000";
        end if;
        if v_input_index + 7 < s_input_len_0 then
          o_input_data_0(7 downto 0) <= s_input(to_integer(v_input_index + 7));
        else
          o_input_data_0(7 downto 0) <= b"00000000";
        end if;
        o_input_rd_0 <= '1';
      elsif i_input_rq_0 /= '1' and i_input_rq_1 = '1' then
        v_input_index := unsigned(i_input_adr_1(19 downto 0));
        if v_input_index < s_input_len_1 then
          o_input_data_1(63 downto 56) <= s_input(to_integer(v_input_index + 65536));
        else
          o_input_data_1(63 downto 56) <= b"00000000";
        end if;
        if v_input_index + 1 < s_input_len_1 then
          o_input_data_1(55 downto 48) <= s_input(to_integer(v_input_index + 65537));
        else
          o_input_data_1(55 downto 48) <= b"00000000";
        end if;
        if v_input_index + 2 < s_input_len_1 then
          o_input_data_1(47 downto 40) <= s_input(to_integer(v_input_index + 65538));
        else
          o_input_data_1(47 downto 40) <= b"00000000";
        end if;
        if v_input_index + 3 < s_input_len_1 then
          o_input_data_1(39 downto 32) <= s_input(to_integer(v_input_index + 65539));
        else
          o_input_data_1(39 downto 32) <= b"00000000";
        end if;
        if v_input_index + 4 < s_input_len_1 then
          o_input_data_1(31 downto 24) <= s_input(to_integer(v_input_index + 65540));
        else
          o_input_data_1(31 downto 24) <= b"00000000";
        end if;
        if v_input_index + 5 < s_input_len_1 then
          o_input_data_1(23 downto 16) <= s_input(to_integer(v_input_index + 65541));
        else
          o_input_data_1(23 downto 16) <= b"00000000";
        end if;
        if v_input_index + 6 < s_input_len_1 then
          o_input_data_1(15 downto 8) <= s_input(to_integer(v_input_index + 65542));
        else
          o_input_data_1(15 downto 8) <= b"00000000";
        end if;
        if v_input_index + 7 < s_input_len_1 then
          o_input_data_1(7 downto 0) <= s_input(to_integer(v_input_index + 65543));
        else
          o_input_data_1(7 downto 0) <= b"00000000";
        end if;
        o_input_rd_1 <= '1';
      end if;
      if i_input_rs_0 = '1' then
        o_input_rd_0 <= '0';
      end if;
      if i_input_rs_1 = '1' then
        o_input_rd_1 <= '0';
      end if;
    end if;
  end process;

  ---------------------------------------------------------------------------
  -- Stimulus
  ---------------------------------------------------------------------------
  process
    procedure run_engine is
    begin

      o_input_len_0 <= s_input_len_0(19 downto 0);
      o_instr_len_0 <= s_bytecode_len(19 downto 0);
      o_input_blk_0 <= X"0";
      o_start_0 <= '1';
      wait for CLK_PERIOD;
      o_start_0 <= '0';
      wait for CLK_PERIOD;

      o_input_len_1 <= s_input_len_1(19 downto 0);
      o_instr_len_1 <= s_bytecode_len(19 downto 0);
      o_input_blk_1 <= X"1";
      o_start_1 <= '1';
      wait for CLK_PERIOD;
      o_start_1 <= '0';
      wait for CLK_PERIOD;

      wait until (i_done_0 = '1' and i_done_1 = '1') for 1000000 ns;
    end procedure;
  begin

    -- Bytecode
    BYTECODE_REPLACE

    -- Input
    INPUT_REPLACE

    o_rst_0 <= '1';
    o_rst_1 <= '1';
    wait for CLK_PERIOD;

    o_rst_0 <= '0';
    o_rst_1 <= '0';
    wait for CLK_PERIOD;

    run_engine;

    assert i_done_0 = '1' and i_done_1 = '1'
      report "TEST1 FAIL: expected done" severity error;
    assert unsigned(i_endcode_0) = 0 and unsigned(i_endcode_1) = 0
      report "TEST1 FAIL: expected end_code=0, got "
             & integer'image(to_integer(unsigned(i_endcode_0)))
             & ", "
             & integer'image(to_integer(unsigned(i_endcode_1)))
      severity error;

    if i_done_0 = '1' and unsigned(i_endcode_0) = 0
       and i_done_1 = '1' and unsigned(i_endcode_1) = 0
    then
      report "TEST1 PASSED" severity note;
    end if;

    --wait for CLK_PERIOD * 3;
    --o_rst <= '1'; wait for CLK_PERIOD; o_rst <= '0'; wait for CLK_PERIOD;

    --wait for CLK_PERIOD * 5;
    report "ALL TESTS COMPLETE" severity note;
    std.env.stop;
  end process;

end architecture sim;
