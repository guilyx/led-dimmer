----------------------------------------------------------------------------------
-- gradateur_tb: self-checking PWM test. For several brightness values, count
-- the high cycles of MLI over one full 256-cycle period: it must equal refrn
-- (duty = refrn/256), counting up and counting down. The comparator is also
-- checked exhaustively (all 65 536 input pairs).
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity gradateur_tb is
end gradateur_tb;

architecture bench of gradateur_tb is
    constant T : time := 10 ns;
    signal clk : std_logic := '0';
    signal reset : std_logic := '1';
    signal decompt : std_logic := '0';
    signal refrn : std_logic_vector(7 downto 0) := (others => '0');
    signal MLI : std_logic;
    signal StopClock : boolean := false;
    -- standalone comparator
    signal a, b : std_logic_vector(7 downto 0) := (others => '0');
    signal lt : std_logic;

    type duties_t is array (natural range <>) of natural;
    constant DUTIES : duties_t := (0, 1, 64, 128, 200, 255);
begin
    clk <= not clk after T / 2 when not StopClock else '0';

    DUT : entity work.gradateur
        port map (reset => reset, clk => clk, decompt => decompt, refrn => refrn, MLI => MLI);
    CMP : entity work.comparateur port map (refrn => a, modulant => b, MLI => lt);

    process
        variable errs : natural := 0;
        variable high : natural;
        variable expected : std_logic;
    begin
        -- 1) Comparator, exhaustive.
        for i in 0 to 255 loop
            for j in 0 to 255 loop
                a <= std_logic_vector(to_unsigned(i, 8));
                b <= std_logic_vector(to_unsigned(j, 8));
                wait for 1 ns;
                if j < i then expected := '1'; else expected := '0'; end if;
                if lt /= expected then
                    report "comparateur(" & integer'image(i) & ", " & integer'image(j) & ") wrong" severity error;
                    errs := errs + 1;
                end if;
            end loop;
        end loop;

        -- 2) PWM duty cycle, both counting directions.
        wait until falling_edge(clk);
        reset <= '0';
        for dir in 0 to 1 loop
            if dir = 1 then decompt <= '1'; else decompt <= '0'; end if;
            for k in DUTIES'range loop
                refrn <= std_logic_vector(to_unsigned(DUTIES(k), 8));
                for i in 1 to 256 loop wait until falling_edge(clk); end loop;  -- settle one period
                high := 0;
                for i in 1 to 256 loop
                    wait until falling_edge(clk);
                    if MLI = '1' then high := high + 1; end if;
                end loop;
                if high /= DUTIES(k) then
                    report "refrn=" & integer'image(DUTIES(k)) & " decompt=" & integer'image(dir) &
                           ": MLI high " & integer'image(high) & "/256 cycles" severity error;
                    errs := errs + 1;
                else
                    report "refrn=" & integer'image(DUTIES(k)) & " decompt=" & integer'image(dir) &
                           ": duty " & integer'image(high) & "/256 ok";
                end if;
            end loop;
        end loop;

        StopClock <= true;
        if errs = 0 then
            report "gradateur_tb: PASS";
        else
            report "gradateur_tb: FAIL (" & integer'image(errs) & " errors)" severity failure;
        end if;
        wait;
    end process;
end bench;
