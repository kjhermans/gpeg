library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity gpeg_engine_tb is
end entity;

architecture sim of gpeg_engine_tb is

  constant CLK_PERIOD : time := 8 ns;

  signal o_clk         : std_logic := '0';
  signal o_rst         : std_logic := '1';
  signal o_start       : std_logic := '0';
  signal i_done        : std_logic;
  signal i_err         : std_logic;
  signal i_errcode     : std_logic_vector(3 downto 0);
  signal i_endcode     : std_logic_vector(23 downto 0);
  signal o_instr_len   : unsigned(19 downto 0) := (others => '0');
  signal o_instr_max   : unsigned(31 downto 0) := (others => '0');
  signal o_input_len   : unsigned(19 downto 0) := (others => '0');

  signal i_instr_adr    : std_logic_vector(19 downto 0);
  signal i_instr_rq     : std_logic;
  signal o_instr_rd     : std_logic;
  signal i_instr_rs     : std_logic;
  signal o_instr_data   : std_logic_vector(127 downto 0) := (others => '0');

  signal i_input_adr    : std_logic_vector(19 downto 0);
  signal i_input_rq     : std_logic;
  signal o_input_rd     : std_logic;
  signal i_input_rs     : std_logic;
  signal o_input_data   : std_logic_vector(63 downto 0) := (others => '0');

  ---------------------------------------------------------------------------
  -- Memory arrays (oversized; tests select subsets via o_instr_len)
  ---------------------------------------------------------------------------
  type bcode_mem_t is array (0 to 262143) of std_logic_vector(31 downto 0);
  signal bcode_mem : bcode_mem_t := (others => (others => '0'));

  type inp_mem_t is array (0 to 131071) of std_logic_vector(7 downto 0);
  signal inp_mem : inp_mem_t := (others => (others => '0'));

begin

  o_clk <= not o_clk after CLK_PERIOD / 2;

  -- DUT
  uut: entity work.gpeg_engine
    generic map (STACK_DEPTH => 256, BYTECODE_ADDR_W => 20, INPUT_ADDR_W => 20)
    port map (
      i_clk => o_clk, i_rst => o_rst, i_start => o_start,
      o_done => i_done, o_err => i_err,
      o_errcode => i_errcode, o_endcode => i_endcode,
      i_instr_len => o_instr_len, i_instr_max => o_instr_max,
      i_input_len => o_input_len,

      o_instr_adr => i_instr_adr, o_instr_rq => i_instr_rq,
      i_instr_rd => o_instr_rd, i_instr_data => o_instr_data,
      o_instr_rs => i_instr_rs,

      o_input_adr => i_input_adr, o_input_rq => i_input_rq,
      i_input_rd => o_input_rd, i_input_data => o_input_data,
      o_input_rs => i_input_rs
    );

  -- Bytecode BRAM model (registered output, 1‑cycle latency)
  process(o_clk)
    variable v_bcode_index : unsigned(19 downto 0);
  begin
    if rising_edge(o_clk) then
      if i_instr_rq = '1' then
--        report "FETCHING i_instr_adr=" 
--           & integer'image(to_integer(unsigned(i_instr_adr(19 downto 0))));
        v_bcode_index(19 downto 2) := unsigned(i_instr_adr(19 downto 2));
        v_bcode_index(1 downto 0) := b"00";
        if v_bcode_index < o_instr_len then
          o_instr_data(31 downto 0) <= bcode_mem(to_integer(v_bcode_index));
        else
          o_instr_data(31 downto 0) <= x"00000000";
        end if;
        if v_bcode_index + 1 < o_instr_len then
          o_instr_data(63 downto 32) <= bcode_mem(to_integer(v_bcode_index)+1);
        else
          o_instr_data(63 downto 32) <= x"00000000";
        end if;
        if v_bcode_index + 2 < o_instr_len then
          o_instr_data(95 downto 64) <= bcode_mem(to_integer(v_bcode_index)+2);
        else
          o_instr_data(95 downto 64) <= x"00000000";
        end if;
        if v_bcode_index + 3 < o_instr_len then
          o_instr_data(127 downto 96) <= bcode_mem(to_integer(v_bcode_index)+3);
        else
          o_instr_data(127 downto 96) <= x"00000000";
        end if;
        o_instr_rd <= '1';
      end if;
      if i_instr_rs = '1' then
        o_instr_rd <= '0';
      end if;
    end if;
  end process;

  -- Input BRAM model
  process(o_clk)
    variable v_input_index : unsigned(19 downto 0);
  begin
    if rising_edge(o_clk) then
      if i_input_rq = '1' then
--        report "FETCHING i_input_adr=" 
--           & integer'image(to_integer(unsigned(i_input_adr(19 downto 0))));
        v_input_index := unsigned(i_input_adr(19 downto 0));
        if v_input_index < o_input_len then
          o_input_data(63 downto 56) <= inp_mem(to_integer(v_input_index));
        else
          o_input_data(63 downto 56) <= b"00000000";
        end if;
        if v_input_index + 1 < o_input_len then
          o_input_data(55 downto 48) <= inp_mem(to_integer(v_input_index + 1));
        else
          o_input_data(55 downto 48) <= b"00000000";
        end if;
        if v_input_index + 2 < o_input_len then
          o_input_data(47 downto 40) <= inp_mem(to_integer(v_input_index + 2));
        else
          o_input_data(47 downto 40) <= b"00000000";
        end if;
        if v_input_index + 3 < o_input_len then
          o_input_data(39 downto 32) <= inp_mem(to_integer(v_input_index + 3));
        else
          o_input_data(39 downto 32) <= b"00000000";
        end if;
        if v_input_index + 4 < o_input_len then
          o_input_data(31 downto 24) <= inp_mem(to_integer(v_input_index + 4));
        else
          o_input_data(31 downto 24) <= b"00000000";
        end if;
        if v_input_index + 5 < o_input_len then
          o_input_data(23 downto 16) <= inp_mem(to_integer(v_input_index + 5));
        else
          o_input_data(23 downto 16) <= b"00000000";
        end if;
        if v_input_index + 6 < o_input_len then
          o_input_data(15 downto 8) <= inp_mem(to_integer(v_input_index + 6));
        else
          o_input_data(15 downto 8) <= b"00000000";
        end if;
        if v_input_index + 7 < o_input_len then
          o_input_data(7 downto 0) <= inp_mem(to_integer(v_input_index + 7));
        else
          o_input_data(7 downto 0) <= b"00000000";
        end if;
        o_input_rd <= '1';
      end if;
      if i_input_rs = '1' then
        o_input_rd <= '0';
      end if;
    end if;
  end process;

  ---------------------------------------------------------------------------
  -- Stimulus
  ---------------------------------------------------------------------------
  process
    procedure run_engine is
    begin
      o_start <= '1'; wait for CLK_PERIOD;
      o_start <= '0';
      wait until i_done = '1' or i_err = '1'; -- for 5 us;
    end procedure;
  begin

    --BYTECODE--

    --INPUT--

    o_rst <= '1';
    wait for CLK_PERIOD;

    o_rst <= '0';
    wait for CLK_PERIOD;

    run_engine;

    assert i_done = '1'
      report "TEST1 FAIL: expected done" severity error;
    assert unsigned(i_endcode) = 0
      report "TEST1 FAIL: expected end_code=0, got " &
             integer'image(to_integer(unsigned(i_endcode)))
      severity error;
    if i_done = '1' and unsigned(i_endcode) = 0 then
      report "TEST1 PASSED" severity note;
    end if;

    --wait for CLK_PERIOD * 3;
    o_rst <= '1'; wait for CLK_PERIOD; o_rst <= '0'; wait for CLK_PERIOD;

    --wait for CLK_PERIOD * 5;
    report "ALL TESTS COMPLETE" severity note;
    std.env.stop;
  end process;

end architecture sim;
