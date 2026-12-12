library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity control_unit is
    generic (
        image_pixels : integer := 32
    );
    port(
        new_image : in std_logic;
        valid_in : in std_logic;    
        clk : in std_logic;
        ready_out_in_cu : in std_logic;
        rst_n : in std_logic;
        valid_out : out std_logic;
        t_valid_in : out std_logic
    );
end control_unit;

architecture Behavioral of control_unit is

signal t_valid_out, t_t_valid_in, keep_running_en, stop : std_logic := '0';
signal counter_for_valid_out : integer range 0 to image_pixels*image_pixels + 2*image_pixels + 1:= 0;   
signal keep_run : integer range 0 to 4*image_pixels :=0;   

begin

    valid_out <= t_valid_out;
    t_valid_in <= t_t_valid_in;

    process(clk, rst_n)
    begin
        if rst_n = '0' then
            t_valid_out <= '0';
            t_t_valid_in <= '0';
            counter_for_valid_out <= 0;
            keep_running_en <= '0';
            keep_run <= 0;
            stop <='0';

        elsif rising_edge(clk) then
            if ready_out_in_cu = '1' then
                if (valid_in = '0' and keep_running_en = '0') then 
                    t_t_valid_in <= valid_in;
                    t_valid_out <= '0';
                elsif valid_in = '1' then
                    if ( counter_for_valid_out < 2*image_pixels + 2)then
                        t_valid_out <= '0';
                    elsif (counter_for_valid_out >= 2*image_pixels + 2) then 
                        t_valid_out <= '1';
                        if (counter_for_valid_out = image_pixels*image_pixels - 2) then
                            keep_running_en <='1';
                        end if;
                    end if;
                    t_t_valid_in <= valid_in;
                    counter_for_valid_out <= (counter_for_valid_out) + 1;
                elsif(stop = '1') then 
                    t_valid_out <= '0';
                    t_t_valid_in <= '0';
                    counter_for_valid_out <= 0;
                    keep_running_en <= '0';
                    keep_run <= 0;
                    stop <='0';
                        
                elsif (keep_running_en = '1') then 
                    if (keep_run = 2*image_pixels + 2) then
                        stop <= '1';
                    
                    elsif (keep_run = 2*image_pixels + 4) then
                        t_valid_out <= '0';
                        keep_running_en <='0';
                    end if;
                    keep_run <= keep_run + 1;
                        
                end if;
                    
            end if;
        end if;        
    end process;


end Behavioral;