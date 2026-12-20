----------------------------------------------------------------------------------
-- Project by Erwin LEJEUNE
-- Graduate School of Engineering ESTEI
-- PWM comparator: MLI (modulation de largeur d'impulsion = PWM) is high while
-- the carrier (modulant) is below the reference (refrn).
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
----------------------------------------------------------------------------------

entity comparateur is
    Port (
           refrn : in STD_LOGIC_VECTOR (7 downto 0);
           modulant : in STD_LOGIC_VECTOR (7 downto 0);
           MLI : out STD_LOGIC);
end comparateur;

architecture Behavioral of comparateur is
begin
    -- Compare as unsigned numbers. (On plain std_logic_vector, "<" is a
    -- left-to-right dictionary compare: it only matches unsigned order
    -- because both vectors are 8 bits wide.)
    MLI <= '1' when unsigned(modulant) < unsigned(refrn) else '0';
end Behavioral;
