library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity d_flip_flop_generic is
    generic (
        N : integer := 8  
    );
    port (
        clk   : in  std_logic;
        reset : in  std_logic;
        en    : in  std_logic;
        d     : in  std_logic_vector(N-1 downto 0);
        q     : out std_logic_vector(N-1 downto 0)
    );
end d_flip_flop_generic;

architecture Behavioral of d_flip_flop_generic is
begin
    process(clk, reset)
    begin
        if reset = '1' then
            q <= (others => '0');
        elsif rising_edge(clk) then
            if en = '1'then 
                q <= d;
            end if;
            
        end if;
    end process;
end Behavioral;