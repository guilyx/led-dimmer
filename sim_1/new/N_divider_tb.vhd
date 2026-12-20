----------------------------------------------------------------------------------
-- N_divider_tb: self-checking, for N = 2, 7 and 10. tick must come every N
-- cycles for exactly one cycle; clk_div must have period N and be low for
-- N/2 cycles.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity N_divider_check is
    generic (N : integer);
    port (clk, RAZ, done : in std_logic; errors : out natural := 1);  -- 1 until the check has run
end N_divider_check;

architecture bench of N_divider_check is
    signal tick, clk_div : std_logic;
begin
    DUT : entity work.N_divider generic map (N => N)
        port map (RAZ => RAZ, clk => clk, tick => tick, clk_div => clk_div);

    process
        variable errs : natural := 0;
        variable cyc, last_tick, last_rise, last_fall, ticks : integer := -1;
        variable prev_div : std_logic := '0';
        procedure fail (msg : string) is
        begin
            report "N=" & integer'image(N) & ": " & msg severity error;
            errs := errs + 1;
        end procedure;
    begin
        wait until RAZ = '0';
        ticks := 0;
        cyc := 0;
        loop
            wait until rising_edge(clk) or done = '1';
            exit when done = '1';
            wait for 1 ns;
            exit when done = '1';
            cyc := cyc + 1;
            if tick = '1' then
                if last_tick >= 0 and cyc - last_tick /= N then
                    fail("tick period " & integer'image(cyc - last_tick));
                end if;
                last_tick := cyc;
                ticks := ticks + 1;
            end if;
            if clk_div = '1' and prev_div = '0' then
                if last_rise >= 0 and cyc - last_rise /= N then
                    fail("clk_div period " & integer'image(cyc - last_rise));
                end if;
                last_rise := cyc;
            elsif clk_div = '0' and prev_div = '1' then
                last_fall := cyc;
            end if;
            -- low time = distance from a fall to the next rise
            if clk_div = '1' and prev_div = '0' and last_fall >= 0 and cyc - last_fall /= N / 2 then
                fail("clk_div low for " & integer'image(cyc - last_fall) & " cycles, expected " & integer'image(N / 2));
            end if;
            prev_div := clk_div;
        end loop;
        if ticks < 10 then fail("only " & integer'image(ticks) & " ticks"); end if;
        report "N=" & integer'image(N) & ": " & integer'image(ticks) & " periods checked";
        errors <= errs;
        wait;
    end process;
end bench;

----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity N_divider_tb is
end N_divider_tb;

architecture bench of N_divider_tb is
    constant T : time := 10 ns;
    signal clk : std_logic := '0';
    signal RAZ, done : std_logic := '1';
    signal e2, e7, e10 : natural;
begin
    clk <= not clk after T / 2 when done = '0' or RAZ = '1' else '0';

    C2  : entity work.N_divider_check generic map (N => 2)  port map (clk, RAZ, done, e2);
    C7  : entity work.N_divider_check generic map (N => 7)  port map (clk, RAZ, done, e7);
    C10 : entity work.N_divider_check generic map (N => 10) port map (clk, RAZ, done, e10);

    process
    begin
        done <= '0';
        wait for 25 ns;
        RAZ <= '0';
        wait for 200 * T;
        done <= '1';
        wait for 5 * T;                -- let the checkers finish
        if e2 + e7 + e10 = 0 then
            report "N_divider_tb: PASS";
        else
            report "N_divider_tb: FAIL (" & integer'image(e2 + e7 + e10) & " errors)" severity failure;
        end if;
        wait;
    end process;
end bench;
