----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/29/2026 05:35:42 PM
-- Design Name: 
-- Module Name: logreg_core - Behavioral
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
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

use work.logreg_pkg1.all;

entity logreg_core is
    port (
        clk         : in  std_logic;
        rst_n       : in  std_logic;
        start       : in  std_logic;

        x0          : in  signed(7 downto 0);
        x1          : in  signed(7 downto 0);
        x2          : in  signed(7 downto 0);
        x3          : in  signed(7 downto 0);

        threshold   : in  unsigned(7 downto 0);

        busy        : out std_logic;
        done        : out std_logic;

        class_out   : out std_logic;
        probability : out unsigned(7 downto 0); --ket qua sigmoid
        acc_out     : out signed(31 downto 0) --ket qua MAC
    );
end entity logreg_core;

architecture RTL of logreg_core is

    -- Khai bao FSM
    type state_t is (
        IDLE,
        MAC,
        OUTPUT_RESULT
    );
    signal state : state_t := IDLE;

    -- Thanh ghi luu 4 dac trung
    signal x_reg : int8_array_t;
    -- Thanh ghi luu nguong
    signal threshold_reg : uint8_t;
    -- Chi so dac trung
    signal index_reg : integer range 0 to 3;
    -- Ket qua phep nhan INT8 x INT8
    signal product : signed(15 downto 0);
    -- Thanh ghi cong don
    signal acc_reg : int32_t;

    -- Tin hieu giao tiep Sigmoid LUT
    signal lut_addr : uint8_t;
    signal lut_data : uint8_t;

begin

    -- bo nhan
    product <= x_reg(index_reg) * WEIGHTS(index_reg);

    -- tao dia chi sigmoid lut
    process(acc_reg)
        variable addr_temp : signed(31 downto 0);
    begin

        addr_temp := shift_right(acc_reg, 6) + to_signed(128, 32);

        if addr_temp < to_signed(0, 32) then
            lut_addr <= to_unsigned(0, 8);
        elsif addr_temp > to_signed(255, 32) then
            lut_addr <= to_unsigned(255, 8);
        else
            lut_addr <= unsigned(addr_temp(7 downto 0));
        end if;
    end process;

    -- sigmoid lut
    u_sigmoid : entity work.sigmoid_lut
        port map (
            addr => lut_addr,
            data => lut_data
        );

    -- FSM DIEU KHIEN
    process(clk, rst_n)
    begin
        if rst_n = '0' then
            state         <= IDLE;
            index_reg     <= 0;

            x_reg         <= (others => (others => '0'));
            threshold_reg <= DEFAULT_THRESHOLD;

            acc_reg       <= (others => '0');
            acc_out       <= (others => '0');
            probability   <= (others => '0');

            busy          <= '0';
            done          <= '0';
            class_out     <= '0';
        elsif rising_edge(clk) then
            -- DONE chi duoc kich hoat trong 1 chu ky
            done <= '0';
            case state is
                when IDLE =>
                    busy <= '0';
                    if start = '1' then
                        -- Luu du lieu dau vao
                        x_reg(0) <= x0;
                        x_reg(1) <= x1;
                        x_reg(2) <= x2;
                        x_reg(3) <= x3;

                        threshold_reg <= threshold;

                        -- Khoi tao MAC
                        acc_reg   <= BIAS;
                        index_reg <= 0;

                        busy  <= '1';
                        state <= MAC;
                    end if;
                when MAC =>
                    acc_reg <= acc_reg + resize(product, 32);
                    if index_reg = 3 then
                        state <= OUTPUT_RESULT;
                    else
                        index_reg <= index_reg + 1;
                    end if;

                when OUTPUT_RESULT =>

                    acc_out     <= acc_reg;
                    probability <= lut_data;
                    -- So sanh nguong phan lop
                    if lut_data >= threshold_reg then
                        class_out <= '1';
                    else
                        class_out <= '0';
                    end if;
                    busy  <= '0';
                    done  <= '1';
                    state <= IDLE;
            end case;
        end if;
    end process;
end architecture RTL;

