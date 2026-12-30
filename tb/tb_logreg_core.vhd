----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/29/2026 05:44:15 PM
-- Design Name: 
-- Module Name: tb_logreg_core - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
library STD;
use STD.ENV.ALL;

entity tb_logreg_core is
end entity;

architecture SIM of tb_logreg_core is

    constant CLK_PERIOD : time := 10 ns;

    signal clk   : std_logic := '0';
    signal rst_n : std_logic := '0';
    signal start : std_logic := '0';

    signal x0 : signed(7 downto 0) := (others => '0');
    signal x1 : signed(7 downto 0) := (others => '0');
    signal x2 : signed(7 downto 0) := (others => '0');
    signal x3 : signed(7 downto 0) := (others => '0');

    signal threshold : unsigned(7 downto 0) := to_unsigned(128, 8);

    signal busy        : std_logic;
    signal done        : std_logic;
    signal class_out   : std_logic;
    signal probability : unsigned(7 downto 0);
    signal acc_out     : signed(31 downto 0);

begin

    -- Clock 100 MHz
    clk <= not clk after CLK_PERIOD / 2;

    DUT : entity work.logreg_core
        port map (
            clk         => clk,
            rst_n       => rst_n,
            start       => start,
            x0          => x0,
            x1          => x1,
            x2          => x2,
            x3          => x3,
            threshold   => threshold,
            busy        => busy,
            done        => done,
            class_out   => class_out,
            probability => probability,
            acc_out     => acc_out
        );

    stimulus : process
    begin
        -- RESET
        rst_n <= '0';
        wait for 50 ns;

        wait until falling_edge(clk);
        rst_n <= '1';

        -- TEST 1: VERSICOLOR
        wait until falling_edge(clk);

        x0 <= to_signed(-37, 8);
        x1 <= to_signed(8, 8);
        x2 <= to_signed(-33, 8);
        x3 <= to_signed(-30, 8);

        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait until done = '1' for 200 ns;
        assert done = '1'
            report "TEST 1 TIMEOUT"
            severity failure;

        assert acc_out = to_signed(-3923, 32)
            report "TEST 1: ACC ERROR"
            severity failure;

        assert probability = to_unsigned(5, 8)
            report "TEST 1: SIGMOID ERROR"
            severity failure;

        assert class_out = '0'
            report "TEST 1: CLASS ERROR"
            severity failure;

        report "TEST 1 PASS - VERSICOLOR"
            severity note;

        -- TEST 2: VIRGINICA
        wait until falling_edge(clk);

        x0 <= to_signed(-1, 8);
        x1 <= to_signed(39, 8);
        x2 <= to_signed(43, 8);
        x3 <= to_signed(57, 8);

        start <= '1';

        wait until falling_edge(clk);
        start <= '0';

        wait until done = '1' for 200 ns;

        assert done = '1'
            report "TEST 2 TIMEOUT"
            severity failure;

        assert acc_out = to_signed(6334, 32)
            report "TEST 2: ACC ERROR"
            severity failure;

        assert probability = to_unsigned(254, 8)
            report "TEST 2: SIGMOID ERROR"
            severity failure;

        assert class_out = '1'
            report "TEST 2: CLASS ERROR"
            severity failure;

        report "TEST 2 PASS - VIRGINICA"
            severity note;

        report "ALL TESTS PASSED"
            severity note;
        stop;
        wait;
    end process;
end architecture SIM;

