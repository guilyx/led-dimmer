----------------------------------------------------------------------------------
-- Project by Erwin LEJEUNE
-- Graduate School of Engineering ESTEI
-- LED dimmer (gradateur): an 8-bit counter is the PWM carrier, the comparator
-- turns refrn into a duty cycle of refrn/256. One PWM period = 256 clk cycles
-- (390.625 kHz from the ZedBoard's 100 MHz clock).
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
----------------------------------------------------------------------------------

entity gradateur is
    Port (
          reset : in STD_LOGIC;
          clk : in STD_LOGIC;
          decompt : in STD_LOGIC;
          refrn : in STD_LOGIC_VECTOR (7 downto 0);  -- brightness 0..255
          MLI : out STD_LOGIC                        -- PWM output to the LED
          );
end gradateur;

architecture Behavioral of gradateur is
    signal modulantS : std_logic_vector(7 downto 0);
begin
    COMPT : entity work.compteur8bits
        port map (reset => reset, clk => clk, decompt => decompt, S => modulantS);
    COMP : entity work.comparateur
        port map (refrn => refrn, modulant => modulantS, MLI => MLI);
end Behavioral;
