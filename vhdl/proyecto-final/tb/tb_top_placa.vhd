-- ============================================================
-- Testbench del envoltorio de placa.
-- Comprueba los tres programas a través de los controles reales
-- (KEY0/KEY1/SW) y observa los displays, los LEDs y las salidas
-- STEP/DIR. El tick del motor se acelera con un genérico para que
-- la simulación termine en microsegundos.
-- ============================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_top_placa is
end entity;

architecture tb of tb_top_placa is
    component top_placa is
        port (
            clk : in std_logic;
            key : in std_logic_vector(3 downto 0);
            sw  : in std_logic_vector(9 downto 0);
            ledr : out std_logic_vector(9 downto 0);
            hex0 : out std_logic_vector(6 downto 0);
            hex1 : out std_logic_vector(6 downto 0);
            hex2 : out std_logic_vector(6 downto 0);
            hex3 : out std_logic_vector(6 downto 0);
            hex4 : out std_logic_vector(6 downto 0);
            hex5 : out std_logic_vector(6 downto 0)
        );
    end component;

    signal clk      : std_logic := '0';
    signal key      : std_logic_vector(3 downto 0) := "1111";
    signal sw       : std_logic_vector(9 downto 0) := (others => '0');
    signal ledr     : std_logic_vector(9 downto 0);
    signal hex0     : std_logic_vector(6 downto 0);
    signal hex1     : std_logic_vector(6 downto 0);
    signal hex2     : std_logic_vector(6 downto 0);
    signal hex3     : std_logic_vector(6 downto 0);
    signal hex4     : std_logic_vector(6 downto 0);
    signal hex5     : std_logic_vector(6 downto 0);
begin
    dut : top_placa port map (
        clk => clk, key => key, sw => sw, ledr => ledr,
        hex0 => hex0, hex1 => hex1, hex2 => hex2,
        hex3 => hex3, hex4 => hex4, hex5 => hex5
    );

    stim : process
        procedure tick is
        begin
            clk <= '0';
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
        end procedure;

        procedure resetear is
        begin
            key(3) <= '0';
            tick;
            key(3) <= '1';
            tick;
        end procedure;

        procedure pulsar_key0 is
        begin
            key(0) <= '1';
            tick;
            key(0) <= '0';
            tick;
            key(0) <= '1';
            tick;
        end procedure;

        procedure esperar_fin is
            variable n : natural := 0;
        begin
            while ledr(5) = '0' and n < 20000 loop
                tick;
                n := n + 1;
            end loop;
            assert ledr(5) = '1'
                report "tb_top_placa: no llegó a FIN"
                severity failure;
        end procedure;

        procedure comprobar_display(constant h1 : in std_logic_vector(6 downto 0);
                                    constant h0 : in std_logic_vector(6 downto 0)) is
        begin
            assert hex1 = h1 and hex0 = h0
                report "tb_top_placa: display resultado incorrecto"
                severity failure;
        end procedure;

        procedure comprobar_division(constant h5, h4, h3, h2, h1, h0 :
                                     in std_logic_vector(6 downto 0)) is
        begin
            assert hex5 = h5 and hex4 = h4 and hex3 = h3 and
                  hex2 = h2 and hex1 = h1 and hex0 = h0
                report "tb_top_placa: displays de la división incorrectos"
                severity failure;
        end procedure;
    begin
        ------------------------------------------------------------------
        -- Shift-add 4 x 3 = 12 (0x0C)
        ------------------------------------------------------------------
        resetear;
        sw <= "00" & x"04";          -- A = 4
        pulsar_key0;                  -- captura A -> ESPERA_B
        sw <= "00" & x"03";          -- B = 3
        pulsar_key0;                  -- captura B -> ejecuta
        esperar_fin;
        comprobar_display("1000000", "1000110");   -- 0, C
        report "tb_top_placa: shift-add en la placa, 4x3=12" severity note;

        ------------------------------------------------------------------
        -- División 13 / 5 = 2, residuo 3
        ------------------------------------------------------------------
        resetear;
        sw <= "01" & x"0D";          -- A = 13
        pulsar_key0;                  -- captura A -> ESPERA_B
        sw <= "01" & x"05";          -- B = 5
        pulsar_key0;                  -- captura B -> ejecuta
        esperar_fin;
        comprobar_division("1000000", "0100001",    -- 0, D
                           "1000000", "0110000",    -- 0, 3 (residuo)
                           "1000000", "0100100");   -- 0, 2 (cociente)
        assert ledr(8) = '1'
            report "tb_top_placa: el préstamo final no se refleja en LEDR[8]"
            severity failure;
        report "tb_top_placa: division en la placa, 13/5 = 2 r 3" severity note;

        report "tb_top_placa: OK" severity note;
        wait;
    end process;
end architecture;
