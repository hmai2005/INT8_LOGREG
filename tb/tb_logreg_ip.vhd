----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/29/2026 08:19:10 PM
-- Design Name: 
-- Module Name: tb_logreg_ip - Behavioral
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

library STD;
use STD.ENV.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity tb_logreg_ip is
end entity;

architecture SIM of tb_logreg_ip is

    constant CLK_PERIOD : time := 10 ns;
    constant ADDR_WIDTH : integer := 5;
    constant DATA_WIDTH : integer := 32;

    -- Tín hi?u clock và reset
    signal clk     : std_logic := '0';
    signal reset_n : std_logic := '0';

    -- Kênh ??a ch? ghi AXI
    signal awaddr  : std_logic_vector(4 downto 0) := (others => '0');
    signal awprot  : std_logic_vector(2 downto 0) := (others => '0');
    signal awvalid : std_logic := '0';
    signal awready : std_logic;

    -- Kênh d? li?u ghi AXI
    signal wdata  : std_logic_vector(31 downto 0) := (others => '0');
    signal wstrb  : std_logic_vector(3 downto 0) := "1111";
    signal wvalid : std_logic := '0';
    signal wready : std_logic;

    -- Kênh ph?n h?i ghi AXI
    signal bresp  : std_logic_vector(1 downto 0);
    signal bvalid : std_logic;
    signal bready : std_logic := '0';

    -- Kênh ??a ch? ??c AXI
    signal araddr  : std_logic_vector(4 downto 0) := (others => '0');
    signal arprot  : std_logic_vector(2 downto 0) := (others => '0');
    signal arvalid : std_logic := '0';
    signal arready : std_logic;

    -- Kênh d? li?u ??c AXI
    signal rdata  : std_logic_vector(31 downto 0);
    signal rresp  : std_logic_vector(1 downto 0);
    signal rvalid : std_logic;
    signal rready : std_logic := '0';

    -- ??a ch? các thanh ghi
    constant REG_CONTROL   : integer := 16#00#;
    constant REG_STATUS    : integer := 16#04#;
    constant REG_FEATURES  : integer := 16#08#;
    constant REG_THRESHOLD : integer := 16#0C#;
    constant REG_RESULT    : integer := 16#10#;
    constant REG_LOGIT     : integer := 16#14#;
    constant REG_ID        : integer := 16#18#;

    -- Tín hi?u theo dõi quá trình ki?m th?
    signal test_index : integer := 0;
    signal pass_count : integer := 0;

    signal result_read : std_logic_vector(31 downto 0) := (others => '0');

    signal logit_read : signed(31 downto 0) := (others => '0');

begin

    -- T?o clock 100 MHz
    clk <= not clk after CLK_PERIOD / 2;

    -- Kh?i t?o IP c?n ki?m th?
    DUT : entity work.logreg_ip_v1_0
        generic map (
            C_S00_AXI_DATA_WIDTH => DATA_WIDTH,
            C_S00_AXI_ADDR_WIDTH => ADDR_WIDTH
        )
        port map (
            s00_axi_aclk    => clk,
            s00_axi_aresetn => reset_n,

            s00_axi_awaddr  => awaddr,
            s00_axi_awprot  => awprot,
            s00_axi_awvalid => awvalid,
            s00_axi_awready => awready,

            s00_axi_wdata   => wdata,
            s00_axi_wstrb   => wstrb,
            s00_axi_wvalid  => wvalid,
            s00_axi_wready  => wready,

            s00_axi_bresp   => bresp,
            s00_axi_bvalid  => bvalid,
            s00_axi_bready  => bready,

            s00_axi_araddr  => araddr,
            s00_axi_arprot  => arprot,
            s00_axi_arvalid => arvalid,
            s00_axi_arready => arready,

            s00_axi_rdata   => rdata,
            s00_axi_rresp   => rresp,
            s00_axi_rvalid  => rvalid,
            s00_axi_rready  => rready
        );
    stimulus : process
        --ghi thanh ghi axi 
        procedure axi_write (
            constant addr : in integer;
            constant data : in std_logic_vector(31 downto 0)
        ) is
            variable aw_done : boolean := false;
            variable w_done  : boolean := false;
        begin

            wait until falling_edge(clk);

            -- C?p ??a ch? và d? li?u ghi
            awaddr <= std_logic_vector(
                to_unsigned(addr, ADDR_WIDTH)
            );

            wdata   <= data;
            wstrb   <= "1111";
            awvalid <= '1';
            wvalid  <= '1';
            bready  <= '1';
            -- Ch? hoàn thành b?t tay ??a ch? và d? li?u
            while not (aw_done and w_done) loop
                wait until rising_edge(clk);
                if awvalid = '1' and awready = '1' then
                    aw_done := true;
                    awvalid <= '0';
                end if;
                if wvalid = '1' and wready = '1' then
                    w_done := true;
                    wvalid <= '0';
                end if;
            end loop;
            -- Ch? ph?n h?i ghi t? IP
            loop
                wait until rising_edge(clk);
                exit when bvalid = '1';
            end loop;
            assert bresp = "00"
                report "LOI GIAO DICH GHI AXI"
                severity failure;
            bready <= '0';
        end procedure;

        -- ??c thanh ghi AXI
        procedure axi_read (
            constant addr : in integer;
            variable data : out std_logic_vector(31 downto 0)
        ) is
        begin
            wait until falling_edge(clk);
            -- C?p ??a ch? ??c
            araddr <= std_logic_vector(
                to_unsigned(addr, ADDR_WIDTH)
            );
            arvalid <= '1';
            rready  <= '1';
            -- Ch? b?t tay ??a ch? ??c
            loop
                wait until rising_edge(clk);
                exit when arready = '1';
            end loop;
            arvalid <= '0';
            -- Ch? d? li?u tr? v?
            loop
                wait until rising_edge(clk);
                exit when rvalid = '1';
            end loop;
            data := rdata;
            assert rresp = "00"
                report "LOI GIAO DICH DOC AXI"
                severity failure;
            rready <= '0';
        end procedure;

        procedure wait_done is
            variable status_data :
                std_logic_vector(31 downto 0);
        begin
            for i in 0 to 99 loop
                axi_read(REG_STATUS, status_data);
                -- Bit 1 là tr?ng thái DONE
                if status_data(1) = '1' then
                    return;
                end if;
            end loop;
            assert false
                report "TIMEOUT: LOI LOGREG CHUA HOAN THANH"
                severity failure;
        end procedure;
        variable read_value :
            std_logic_vector(31 downto 0);
    begin
        reset_n <= '0';
        wait for 50 ns;
        wait until falling_edge(clk);
        
        reset_n <= '1';
        wait for 20 ns;

        axi_read(REG_ID, read_value);

        assert read_value = x"4C524731"
            report "SAI MA NHAN DANG IP"
            severity failure;
        report "IP ID CHECK: PASS"
            severity note;

        -- Ki?m tra ng??ng m?c ??nh sau reset
        axi_read(REG_THRESHOLD, read_value);

        assert read_value = x"00000080"
            report "SAI NGUONG MAC DINH"
            severity failure;
        report "DEFAULT THRESHOLD CHECK: PASS"
            severity note;

        --------------------------------------------------
        -- test 1 
        -- x0 = -37, x1 = 8, x2 = -33, x3 = -30
        -- Accumulator = -3923
        -- Sigmoid = 5, Class = 0
        --------------------------------------------------
        test_index <= 1;

        -- Ghi b?n ??c tr?ng ??u vào
        axi_write(REG_FEATURES, x"E2DF08DB");
        -- Ki?m tra d? li?u ??u vào ?ã ???c l?u
        axi_read(REG_FEATURES, read_value);
        assert read_value = x"E2DF08DB"
            report "TEST 1: SAI THANH GHI FEATURES"
            severity failure;
        -- Ghi ng??ng phân l?p b?ng 128
        axi_write(REG_THRESHOLD, x"00000080");
        -- B?t ??u suy lu?n
        axi_write(REG_CONTROL, x"00000001");
        
        wait_done;

        -- ??c và ki?m tra k?t qu? Sigmoid, Class
        axi_read(REG_RESULT, read_value);
        result_read <= read_value;
        assert read_value = x"00000005"
            report "TEST 1: SAI RESULT"
            severity failure;
        -- ??c và ki?m tra k?t qu? MAC
        axi_read(REG_LOGIT, read_value);
        logit_read <= signed(read_value);

        assert signed(read_value) = to_signed(-3923, 32)
            report "TEST 1: SAI LOGIT"
            severity failure;
        pass_count <= 1;
        report "TEST 1: PASS"
            severity note;
        wait for 50 ns;

        --------------------------------------------------
        -- test 2 
        -- x0 = -1, x1 = 39, x2 = 43, x3 = 57
        -- Accumulator = 6334
        -- Sigmoid = 254, Class = 1
        --------------------------------------------------
        test_index <= 2;
        -- Ghi b?n ??c tr?ng ??u vào
        axi_write(REG_FEATURES, x"392B27FF");
        -- Ki?m tra d? li?u ??u vào ?ã ???c l?u
        axi_read(REG_FEATURES, read_value);
        assert read_value = x"392B27FF"
            report "TEST 2: SAI THANH GHI FEATURES"
            severity failure;
        -- Ghi ng??ng phân l?p b?ng 128
        axi_write(REG_THRESHOLD, x"00000080");
        -- B?t ??u suy lu?n
        axi_write(REG_CONTROL, x"00000001");
        -- Ch? hoàn thành
        wait_done;
        -- ??c và ki?m tra k?t qu? Sigmoid, Class
        axi_read(REG_RESULT, read_value);
        result_read <= read_value;
        assert read_value = x"000001FE"
            report "TEST 2: SAI RESULT"
            severity failure;
        -- ??c và ki?m tra k?t qu? MAC
        axi_read(REG_LOGIT, read_value);
        logit_read <= signed(read_value);
        assert signed(read_value) = to_signed(6334, 32)
            report "TEST 2: SAI LOGIT"
            severity failure;
        pass_count <= 2;
        report "TEST 2: PASS"
            severity note;

        report "================================"
            severity note;
        report "TOTAL TEST SAMPLES : 2"
            severity note;
        report "PASSED             : 2"
            severity note;
        report "FAILED             : 0"
            severity note;
        report "ALL AXI4-LITE TESTS PASSED"
            severity note;
        report "================================"
            severity note;
        wait for 50 ns;
        stop;
        wait;
    end process;

    watchdog : process
    begin
        wait for 100 us;
        assert false
            report "SIMULATION TIMEOUT"
            severity failure;
        wait;
    end process;
end architecture SIM;

