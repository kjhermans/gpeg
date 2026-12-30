library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spi_master_tb is
end entity;

architecture sim of spi_master_tb is

  constant CLK_PERIOD : time := 50 ns; -- 20Mb SPI line

  signal o_clk         : std_logic := '0';
  signal o_select      : std_logic := '1';
  signal o_mosi        : std_logic := '0';
  signal i_miso        : std_logic;

  type inp_mem_t is array (0 to 131071) of std_logic_vector(7 downto 0);
  signal s_input : inp_mem_t := (others => (others => '0'));
  signal s_input_len : unsigned(16 downto 0);

  signal s_input_byte : unsigned(16 downto 0) := (others => '0');
  signal s_input_bit : unsigned(4 downto 0) := (others => '0');

begin

  o_clk <= not o_clk after CLK_PERIOD / 2;

  -- DUT
  uut: entity work.spisync
    port map (
      i_spi_clk => o_clk,
      i_spi_mosi => o_mosi,
      o_spi_miso => i_miso,
      i_spi_select => o_select
    );

  process(o_clk)
  begin
    if rising_edge(o_clk) then
      o_mosi <= s_input(s_input_byte)(s_input_bit);
      if (s_input_bit = '8') then
        s_input_bit = '0';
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

    --INPUT--

    wait until s_input_byte > s_input_len;
    report "ALL TESTS COMPLETE" severity note;
    std.env.stop;

  end process;

end architecture sim;
