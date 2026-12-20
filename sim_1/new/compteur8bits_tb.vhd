----------------------------------------------------------------------------------
-- compteur8bits_tb: self-checking. Reset, a full turn up (255 -> 0 wrap),
-- down through 0 -> 255, and an asynchronous reset between clock edges.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity compteur8bits_tb is
end compteur8bits_tb;

architecture bench of compteur8bits_tb is
    constant T : time := 10 ns;            -- 100 MHz, like the ZedBoard
    signal clk : std_logic := '0';
    signal reset : std_logic := '1';
    signal decompt : std_logic := '0';
    signal S : std_logic_vector(7 downto 0);
    signal StopClock : boolean := false;
begin
    clk <= not clk after T / 2 when not StopClock else '0';

    M : entity work.compteur8bits port map (clk => clk, reset => reset, decompt => decompt, S => S);

    process
        variable errs : natural := 0;
        variable expected : integer := 0;
        procedure check (msg : string) is
        begin
            if to_integer(unsigned(S)) /= expected then
                report msg & ": S = " & integer'image(to_integer(unsigned(S))) &
                       ", expected " & integer'image(expected) severity error;
                errs := errs + 1;
            end if;
        end procedure;
    begin
        wait for 3 * T;
        check("in reset");
        wait until falling_edge(clk);
        reset <= '0';
        for i in 1 to 300 loop                         -- past the 255 -> 0 wrap
            wait until falling_edge(clk);
            expected := (expected + 1) mod 256;
            check("up, step " & integer'image(i));
        end loop;
        decompt <= '1';
        for i in 1 to 300 loop                         -- past the 0 -> 255 wrap
            wait until falling_edge(clk);
            expected := (expected + 255) mod 256;
            check("down, step " & integer'image(i));
        end loop;
        wait for T / 4;                                -- between two edges
        reset <= '1';
        wait for 1 ns;
        expected := 0;
        check("asynchronous reset");

        StopClock <= true;
        if errs = 0 then
            report "compteur8bits_tb: PASS";
        else
            report "compteur8bits_tb: FAIL (" & integer'image(errs) & " errors)" severity failure;
        end if;
        wait;
    end process;
end bench;
