----------------------------------------------------------------------------------
-- Project by Erwin LEJEUNE
-- Graduate School of Engineering ESTEI
-- 8-bit up/down counter (wraps 255 <-> 0). Only numeric_std: the 2018
-- version mixed numeric_std with the non-standard std_logic_arith and
-- std_logic_signed, which declare conflicting types and operators.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
----------------------------------------------------------------------------------

entity compteur8bits is
    Port (
           reset : in STD_LOGIC;    -- asynchronous, active high
           clk : in STD_LOGIC;
           S : out STD_LOGIC_VECTOR (7 downto 0);
           decompt : in STD_LOGIC); -- '0' counts up, '1' counts down
end compteur8bits;

architecture Behavioral of compteur8bits is
    signal tempo : unsigned(7 downto 0);
begin
    process(clk, reset)
    begin
        if reset = '1' then
            tempo <= (others => '0');
        elsif rising_edge(clk) then
            if decompt = '0' then
                tempo <= tempo + 1;
            else
                tempo <= tempo - 1;
            end if;
        end if;
    end process;

    S <= std_logic_vector(tempo);
end Behavioral;
