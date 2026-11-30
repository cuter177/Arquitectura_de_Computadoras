-- ============================================================
-- Testbench de integración del programa de división entera:
-- control_gen + datapath3_rtl. EXT1 presenta A en el paso 33 y B
-- en el paso 35. Comprueba cociente (acc_q) y residuo (rf1_q).
-- ============================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.microcodigo_pkg.all;

entity tb_prog_division is
end entity;

architecture tb of tb_prog_division is
    component control_gen is
        generic (PROGRAMA : rom_t := ROM);
        port (
            clk : in std_logic; rst : in std_logic; enable : in std_logic;
            cero : in std_logic; borrow : in std_logic;
            modo : in std_logic_vector(1 downto 0);
            sel_sup : out std_logic_vector(1 downto 0);
            wr_acc : out std_logic; clr_acc : out std_logic;
            addr : out std_logic_vector(2 downto 0); wr_rf : out std_logic;
            op_alu : out std_logic_vector(2 downto 0); sel_inf : out std_logic;
            sh : out std_logic_vector(1 downto 0); out_en : out std_logic;
            g_dato : out std_logic_vector(ANCHO_DATO - 1 downto 0);
            g_wr : out std_logic; g_en : out std_logic;
            fin : out std_logic; paso : out std_logic_vector(ANCHO_PASO - 1 downto 0);
            ciclos : out std_logic_vector(15 downto 0)
        );
    end component;

    component datapath3_rtl is
        port (
            clk : in std_logic; rst : in std_logic;
            ext_data : in std_logic_vector(7 downto 0);
            sel_sup : in std_logic_vector(1 downto 0);
            wr_acc : in std_logic; clr_acc : in std_logic;
            addr : in std_logic_vector(2 downto 0); wr_rf : in std_logic;
            op_alu : in std_logic_vector(2 downto 0); sel_inf : in std_logic;
            sh : in std_logic_vector(1 downto 0); out_en : in std_logic;
            cero : out std_logic; borrow : out std_logic;
            dato_out : out std_logic_vector(7 downto 0);
            acc_q : out std_logic_vector(7 downto 0);
            rf_dout : out std_logic_vector(7 downto 0);
            rf1_q : out std_logic_vector(7 downto 0)
        );
    end component;

    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal enable   : std_logic := '1';
    signal modo     : std_logic_vector(1 downto 0) := "01";
    signal a_reg    : std_logic_vector(7 downto 0) := (others => '0');
    signal b_reg    : std_logic_vector(7 downto 0) := (others => '0');
    signal ext_data : std_logic_vector(7 downto 0);
    signal cero     : std_logic;
    signal borrow   : std_logic;
    signal sel_sup  : std_logic_vector(1 downto 0);
    signal wr_acc   : std_logic;
    signal clr_acc  : std_logic;
    signal addr     : std_logic_vector(2 downto 0);
    signal wr_rf    : std_logic;
    signal op_alu   : std_logic_vector(2 downto 0);
    signal sel_inf  : std_logic;
    signal sh       : std_logic_vector(1 downto 0);
    signal out_en   : std_logic;
    signal g_dato   : std_logic_vector(ANCHO_DATO - 1 downto 0);
    signal g_wr     : std_logic;
    signal g_en     : std_logic;
    signal fin      : std_logic;
    signal paso     : std_logic_vector(ANCHO_PASO - 1 downto 0);
    signal ciclos   : std_logic_vector(15 downto 0);
    signal acc_q    : std_logic_vector(7 downto 0);
    signal rf_dout  : std_logic_vector(7 downto 0);
    signal rf1_q    : std_logic_vector(7 downto 0);
    signal dato_out : std_logic_vector(7 downto 0);
begin
    u_control : control_gen port map (
        clk => clk, rst => rst, enable => enable, cero => cero, borrow => borrow,
        modo => modo, sel_sup => sel_sup, wr_acc => wr_acc, clr_acc => clr_acc,
        addr => addr, wr_rf => wr_rf, op_alu => op_alu, sel_inf => sel_inf,
        sh => sh, out_en => out_en, g_dato => g_dato, g_wr => g_wr, g_en => g_en,
        fin => fin, paso => paso, ciclos => ciclos
    );

    u_datapath : datapath3_rtl port map (
        clk => clk, rst => rst, ext_data => ext_data,
        sel_sup => sel_sup, wr_acc => wr_acc, clr_acc => clr_acc,
        addr => addr, wr_rf => wr_rf, op_alu => op_alu, sel_inf => sel_inf,
        sh => sh, out_en => out_en, cero => cero, borrow => borrow,
        dato_out => dato_out, acc_q => acc_q, rf_dout => rf_dout, rf1_q => rf1_q
    );

    process (paso, a_reg, b_reg)
    begin
        ext_data <= (others => '0');
        if not is_x(paso) then
            case to_integer(unsigned(paso)) is
                when 33 => ext_data <= a_reg;
                when 35 => ext_data <= b_reg;
                when others => null;
            end case;
        end if;
    end process;

    stim : process
        procedure tick is
        begin
            clk <= '0';
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
        end procedure;

        procedure ejecutar(constant a : in std_logic_vector(7 downto 0);
                           constant b : in std_logic_vector(7 downto 0);
                           constant cociente : in natural;
                           constant residuo : in natural) is
            variable n : natural := 0;
        begin
            a_reg <= a;
            b_reg <= b;
            rst <= '1';
            tick;
            rst <= '0';
            while fin = '0' and n < 20000 loop
                tick;
                n := n + 1;
            end loop;
            tick;                       -- ejecutar la última microinstrucción

            assert fin = '1'
                report "tb_prog_division: no terminó" severity failure;
            assert to_integer(unsigned(acc_q)) = cociente
                report "tb_prog_division: " &
                       integer'image(to_integer(unsigned(a))) & "/" &
                       integer'image(to_integer(unsigned(b))) &
                       " cociente " & integer'image(to_integer(unsigned(acc_q))) &
                       ", esperaba " & integer'image(cociente)
                severity failure;
            assert to_integer(unsigned(rf1_q)) = residuo
                report "tb_prog_division: " &
                       integer'image(to_integer(unsigned(a))) & "/" &
                       integer'image(to_integer(unsigned(b))) &
                       " residuo " & integer'image(to_integer(unsigned(rf1_q))) &
                       ", esperaba " & integer'image(residuo)
                severity failure;
            report "tb_prog_division: " &
                   integer'image(to_integer(unsigned(a))) & "/" &
                   integer'image(to_integer(unsigned(b))) & " = " &
                   integer'image(cociente) & " r " & integer'image(residuo) &
                   " en " & integer'image(n) & " microciclos"
                severity note;
        end procedure;
    begin
        enable <= '1';
        modo   <= "01";

        ejecutar(x"0C", x"03", 4, 0);    -- 12/3 = 4, residuo 0
        ejecutar(x"0D", x"05", 2, 3);    -- 13/5 = 2, residuo 3
        ejecutar(x"07", x"09", 0, 7);    -- 7/9 = 0, residuo 7
        ejecutar(x"64", x"0A", 10, 0);   -- 100/10 = 10, residuo 0
        ejecutar(x"05", x"00", 0, 5);    -- división entre cero: Q=0, R=A
        ejecutar(x"FF", x"01", 255, 0);  -- 255/1 = 255, residuo 0

        report "tb_prog_division: OK" severity note;
        wait;
    end process;
end architecture;
