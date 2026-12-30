----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/29/2026 07:36:50 PM
-- Design Name: 
-- Module Name: tb_logreg_iris - Behavioral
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
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC_TEXTIO.ALL;

library STD;
use STD.TEXTIO.ALL;
use STD.ENV.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity tb_logreg_iris is
end entity;

architecture SIM of tb_logreg_iris is

    constant CLK_PERIOD : time := 10 ns;

    constant DATA_PATH : string := "D:/FPGA/vivado/VHDL/TK_HTN/LOGREG/data/";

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

    signal sample_index : integer := 0;
    signal pass_count   : integer := 0;
    signal fail_count   : integer := 0;

begin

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

        file fx : text open read_mode
            is DATA_PATH & "x.mem";
        file fa : text open read_mode
            is DATA_PATH & "a.mem";
        file fp : text open read_mode
            is DATA_PATH & "p.mem";
        variable lx, la, lp : line;

        variable x_ref : std_logic_vector(31 downto 0);
        variable a_ref : std_logic_vector(31 downto 0);
        variable p_ref : std_logic_vector(7 downto 0);
        variable c_ref : std_logic;

        variable passed : integer := 0;
        variable failed : integer := 0;

    begin

        rst_n <= '0';
        wait for 50 ns;
        wait until falling_edge(clk);
        rst_n <= '1';
        for i in 0 to 99 loop
            sample_index <= i + 1;

            assert not endfile(fx)
                and not endfile(fa)
                and not endfile(fp)
                report "NOT ENOUGH TEST DATA"
                severity failure;
            -- Doc du lieu tu 3 file
            readline(fx, lx);
            hread(lx, x_ref);

            readline(fa, la);
            hread(la, a_ref);

            readline(fp, lp);
            hread(lp, p_ref);

            -- Xac dinh class tham chieu
            if unsigned(p_ref) >= threshold then
                c_ref := '1';
            else
                c_ref := '0';
            end if;
            -- Cap du lieu dau vao
            wait until falling_edge(clk);

            x0 <= signed(x_ref(7 downto 0));
            x1 <= signed(x_ref(15 downto 8));
            x2 <= signed(x_ref(23 downto 16));
            x3 <= signed(x_ref(31 downto 24));

            start <= '1';

            wait until falling_edge(clk);
            start <= '0';

            -- Cho FPGA tinh toan
            wait until done = '1' for 200 ns;

            assert done = '1'
                report "TIMEOUT"
                severity failure;

            -- So sanh RTL voi Python
            if acc_out = signed(a_ref)
                and probability = unsigned(p_ref)
                and class_out = c_ref then

                passed := passed + 1;
                pass_count <= passed;

                report "SAMPLE "
                    & integer'image(i + 1)
                    & " PASS"
                    severity note;

            else

                failed := failed + 1;
                fail_count <= failed;

                report "SAMPLE "
                    & integer'image(i + 1)
                    & " FAIL"
                    & " | ACC RTL="
                    & integer'image(to_integer(acc_out))
                    & " | ACC REF="
                    & integer'image(to_integer(signed(a_ref)))
                    & " | P RTL="
                    & integer'image(to_integer(probability))
                    & " | P REF="
                    & integer'image(to_integer(unsigned(p_ref)))
                    severity warning;

            end if;
        end loop;

        assert endfile(fx)
            and endfile(fa)
            and endfile(fp)
            report "EXTRA TEST DATA"
            severity failure;
        report "========================"
            severity note;
        report "TOTAL  : 100"
            severity note;
        report "PASSED : "
            & integer'image(passed)
            severity note;
        report "FAILED : "
            & integer'image(failed)
            severity note;
        report "========================"
            severity note;
        assert failed = 0
            report "IRIS TEST FAILED"
            severity failure;
        report "ALL IRIS TESTS PASSED"
            severity note;
        wait for 20 ns;
        stop;
        wait;
    end process;
end architecture SIM;
