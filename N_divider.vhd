----------------------------------------------------------------------------------
-- N_divider: divide clk by N.
--   tick    : one clk cycle high every N cycles -> use it as a clock ENABLE.
--   clk_div : registered square wave with period N cycles (50 % duty when N
--             is even). Fine to drive an LED or a pin; do NOT use it as the
--             clock of other flip-flops (that creates a new clock domain).
-- Create Date: 06.12.2018. Refreshed 2026: the 2018 version counted 0..N
-- (period N+1) and decoded clk_div combinationally from the count.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity N_divider is
    generic ( N : integer range 2 to integer'high := 8 );
    Port (
           RAZ     : in  STD_LOGIC;   -- asynchronous reset, active high
           clk     : in  STD_LOGIC;
           tick    : out STD_LOGIC;
           clk_div : out STD_LOGIC);
end N_divider;

architecture Behavioral of N_divider is
    signal count : integer range 0 to N - 1;
begin
    process(clk, RAZ)
    begin
        if RAZ = '1' then
            count   <= 0;
            tick    <= '0';
            clk_div <= '0';
        elsif rising_edge(clk) then
            tick <= '0';
            if count = N - 1 then
                count <= 0;
                tick  <= '1';
            else
                count <= count + 1;
            end if;
            -- Registered, so no glitches: low for N/2 cycles, high for the rest.
            if count = N - 1 or count < N / 2 - 1 then
                clk_div <= '0';
            else
                clk_div <= '1';
            end if;
        end if;
    end process;
end Behavioral;
