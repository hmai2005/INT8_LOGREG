----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/29/2026 11:17:52 PM
-- Design Name: 
-- Module Name: tb_logreg_stress - Behavioral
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


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;

library std;
use std.textio.all;
use std.env.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity tb_logreg_stress is
end entity;

architecture sim of tb_logreg_stress is

    constant CLK_PERIOD : time := 10 ns;
    constant NUM_VECTORS : integer := 1008;

    signal clk       : std_logic := '0';
    signal rst_n     : std_logic := '0';
    signal start     : std_logic := '0';

    signal x0, x1, x2, x3 : signed(7 downto 0)
                           := (others => '0');

    signal threshold   : unsigned(7 downto 0)
                         := to_unsigned(128, 8);

    signal busy        : std_logic;
    signal done        : std_logic;
    signal class_out   : std_logic;
    signal probability : unsigned(7 downto 0);
    signal acc_out     : signed(31 downto 0);

    -- Tin hieu tham chieu
    signal expected_acc   : signed(31 downto 0);
    signal expected_prob  : unsigned(7 downto 0);
    signal expected_class : std_logic;

    -- Tin hieu thong ke
    signal sample_index : integer := 0;
    signal pass_count   : integer := 0;
    signal fail_count   : integer := 0;

begin

    -- Tao clock 100 MHz
    clk <= not clk after CLK_PERIOD / 2;

    -- Khoi can kiem thu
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

        file fx : text open read_mode is "stress_x.mem";
        file ft : text open read_mode is "stress_t.mem";
        file fa : text open read_mode is "stress_a.mem";
        file fp : text open read_mode is "stress_p.mem";

        variable lx, lt, la, lp : line;

        variable vx : std_logic_vector(31 downto 0);
        variable vt : std_logic_vector(7 downto 0);
        variable va : std_logic_vector(31 downto 0);
        variable vp : std_logic_vector(7 downto 0);

        variable vc : std_logic;

        variable passed : integer := 0;
        variable failed : integer := 0;

    begin

        -- Reset he thong
        rst_n <= '0';
        start <= '0';

        wait for 100 ns;
        wait until falling_edge(clk);

        rst_n <= '1';

        for i in 0 to NUM_VECTORS - 1 loop

            -- Doc du lieu tu file
            readline(fx, lx);
            hread(lx, vx);

            readline(ft, lt);
            hread(lt, vt);

            readline(fa, la);
            hread(la, va);

            readline(fp, lp);
            hread(lp, vp);

            -- Xac dinh class tham chieu
            if unsigned(vp) >= unsigned(vt) then
                vc := '1';
            else
                vc := '0';
            end if;

            -- Cap du lieu dau vao
            wait until falling_edge(clk);

            x0 <= signed(vx(7 downto 0));
            x1 <= signed(vx(15 downto 8));
            x2 <= signed(vx(23 downto 16));
            x3 <= signed(vx(31 downto 24));

            threshold <= unsigned(vt);

            expected_acc   <= signed(va);
            expected_prob  <= unsigned(vp);
            expected_class <= vc;

            -- Phat xung START
            start <= '1';

            wait until falling_edge(clk);
            start <= '0';

            -- Cho khoi suy luan hoan thanh
            wait until done = '1' for 1 us;

            assert done = '1'
                report "TIMEOUT at vector " &
                       integer'image(i)
                severity failure;
            wait for 1 ns;

            -- So sanh ket qua
            if acc_out = signed(va) and
               probability = unsigned(vp) and
               class_out = vc then

                passed := passed + 1;
            else
                failed := failed + 1;
                report "FAIL at vector " &
                       integer'image(i)
                    severity warning;

            end if;
            pass_count   <= passed;
            fail_count   <= failed;
            sample_index <= i + 1;
        end loop;

        wait for 20 ns;

        -- In ket qua tong hop
        report "============================";
        report "STRESS TEST COMPLETED";
        report "TOTAL = " &
               integer'image(NUM_VECTORS);
        report "PASS  = " &
               integer'image(passed);
        report "FAIL  = " &
               integer'image(failed);
        report "============================";
        assert failed = 0
            report "STRESS TEST FAILED"
            severity failure;
        stop;
        wait;
    end process;
end architecture;
