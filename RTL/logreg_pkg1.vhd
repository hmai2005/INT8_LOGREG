----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/29/2026 05:33:19 PM
-- Design Name: 
-- Module Name: logreg_pkg1 - Behavioral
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

package logreg_pkg1 is

    -- Kieu du lieu so nguyen co dau
    subtype int8_t  is signed(7 downto 0);
    subtype int32_t is signed(31 downto 0);

    -- Kieu du lieu so nguyen khong dau
    subtype uint8_t is unsigned(7 downto 0);

    -- Mang gom 4 dac trung hoac 4 trong so
    type int8_array_t is array (0 to 3) of int8_t;

    -- Trong so sau huan luyen va luong tu hoa
    constant WEIGHTS : int8_array_t := (
        to_signed(1, 8),
        to_signed(-10, 8),
        to_signed(55, 8),
        to_signed(73, 8)
    );
    -- He so Bias
    constant BIAS : int32_t :=  to_signed(199, 32);
    -- Nguong phan lop mac dinh
    constant DEFAULT_THRESHOLD : uint8_t := to_unsigned(128, 8);

end package logreg_pkg1;
