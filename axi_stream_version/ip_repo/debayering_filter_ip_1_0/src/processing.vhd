library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;



entity processing is
    generic (
        image_pixels : integer := 32
    );
    port (
        clk : in std_logic;
        rst_n : in std_logic;
        temp_valid_in : in std_logic;
        ready_out_in_processing : in std_logic;
        count : in std_logic_vector(4*image_pixels-1 downto 0);
        p_0_0, p_0_1, p_0_2, p_1_0, p_1_1, p_1_2, p_2_0, p_2_1, p_2_2 : in std_logic_vector(7 downto 0);
        R, G, B : out std_logic_vector(7 downto 0);
        finished : out std_logic
    );
end processing;

architecture Behavioral of processing is

    signal pixel_counter : integer range 0 to image_pixels*image_pixels := 0;
    signal row_index : integer range 0 to image_pixels-1 := 0;
    signal col_index : integer range 0 to image_pixels-1 := 0;
    signal temp_finished : std_logic := '0'; -- Delayed version of temp_valid_in for edge detection
    
    -- FSM
    type S_state_type is (S_IDLE, first_row, last_row, middle, S_finish_image);
    signal S_curr, S_next : S_state_type;
begin


    sequential : process(clk, rst_n)
    begin
        if rst_n = '0' then
            pixel_counter <= 0;
            row_index <= 0;
            col_index <= 0;
            S_curr <= S_IDLE;
        elsif rising_edge(clk) then
            if ready_out_in_processing = '1' then
                if temp_valid_in = '1' then
                    S_curr <= S_next;
                    if(unsigned(count) >= (2*image_pixels) + 2) then
                        row_index <= pixel_counter / image_pixels;
                        col_index <= pixel_counter mod image_pixels;
                        pixel_counter <= pixel_counter + 1;
                        if(pixel_counter = image_pixels*image_pixels) then
                            pixel_counter <= 0;
                            col_index <= 0;
                            row_index <=0;
                                              
                        end if;    
        --                pixel_counter <= pixel_counter + 1;
                    end if;
                end if; 
            end if;
        end if;        
    end process;


    -- Master and Slave FSM combinational logic
--combinational : process(S_curr, count, temp_valid_in, row_index, col_index, pixel_counter)
--combinational : process(S_curr, count, temp_valid_in, row_index, col_index, p_0_0, p_0_1, p_0_2, p_1_0, p_1_1, p_1_2, p_2_0, p_2_1, p_2_2)
combinational : process(all)
    begin
    
        S_next <= S_curr; -- Default to hold state
        R <= (others => '0'); -- Default output
        G <= (others => '0');
        B <= (others => '0');
        temp_finished <= '0';
        
        case S_curr is
            when S_IDLE => 
                
                if ((temp_valid_in = '1') and (unsigned(count)) = 2*image_pixels+2) then
                    S_next <= first_row; -- Start with the first row
                else
                    S_next <=  S_IDLE;    -- Hold state
                end if;

            when first_row =>
                if (col_index = 0) then
                    G <= p_1_1;
                    R <= std_logic_vector(resize((resize(unsigned(p_0_1), 12)) / 2, 8));
                    B <= std_logic_vector(resize((resize(unsigned(p_1_0), 12)) / 2, 8));
                    S_next <= first_row; -- Stay in the first row state until the end of the row

                elsif (col_index = image_pixels - 1) then
                    G <= std_logic_vector(resize((resize(unsigned(p_0_1), 12) + resize(unsigned(p_1_2), 12)) / 4, 8));
                    R <= std_logic_vector(resize((resize(unsigned(p_0_2), 12)) / 4, 8));
                    B <= p_1_1;
                    S_next <= middle; 

                elsif ((col_index) mod 2 = 0) then
                    G <= p_1_1;
                    R <= std_logic_vector(resize((resize(unsigned(p_0_1), 12)) / 2, 8));
                    B <= std_logic_vector(resize((resize(unsigned(p_1_0), 12) + resize(unsigned(p_1_2), 12)) / 2, 8)); 
                    S_next <= first_row;

                elsif ((col_index) mod 2 = 1) then
                    G <= std_logic_vector(resize((resize(unsigned(p_1_2), 12) + resize(unsigned(p_1_0), 12) + resize(unsigned(p_0_1), 12)) / 4, 8));
                    R <= std_logic_vector(resize((resize(unsigned(p_0_0), 12) + resize(unsigned(p_0_2), 12)) / 4, 8));
                    B <= p_1_1;
                    S_next <= first_row;

                end if;
                
            when middle =>
                if( (row_index) mod 2 = 0 and (row_index) > 0) then
                    if ((col_index) = 0) then
                        G <= p_1_1;
                        R <= std_logic_vector(resize((resize(unsigned(p_2_1), 12) + resize(unsigned(p_0_1), 12)) / 2, 8));
                        B <= std_logic_vector(resize((resize(unsigned(p_1_0), 12)) / 2, 8));
                        S_next <= middle; -- Stay in the first row state until the end of the row

                    elsif ((row_index = image_pixels - 2) and (col_index = image_pixels - 1)) then
                        G <= std_logic_vector(resize((resize(unsigned(p_2_1), 12) + resize(unsigned(p_1_2), 12) + resize(unsigned(p_0_1), 12)) / 4, 8));
                        R <= std_logic_vector(resize((resize(unsigned(p_2_2), 12) + resize(unsigned(p_0_2), 12)) / 4, 8));
                        B <= p_1_1;
                        S_next <= last_row;

                    elsif ((col_index) = image_pixels - 1) then
                        G <= std_logic_vector(resize((resize(unsigned(p_2_1), 12) + resize(unsigned(p_1_2), 12) + resize(unsigned(p_0_1), 12)) / 4, 8));
                        R <= std_logic_vector(resize((resize(unsigned(p_2_2), 12) + resize(unsigned(p_0_2), 12)) / 4, 8));
                        B <= p_1_1;
                        S_next <= middle; 

                    elsif ((col_index) mod 2 = 0) then
                        G <= p_1_1;
                        R <= std_logic_vector(resize((resize(unsigned(p_2_1), 12) + resize(unsigned(p_0_1), 12)) / 2, 8));
                        B <= std_logic_vector(resize((resize(unsigned(p_1_0), 12) + resize(unsigned(p_1_2), 12)) / 2, 8)); 
                        S_next <= middle;

                    elsif ((col_index) mod 2 = 1) then
                        G <= std_logic_vector(resize((resize(unsigned(p_1_2), 12) + resize(unsigned(p_1_0), 12) + resize(unsigned(p_2_1), 12) + resize(unsigned(p_0_1), 12)) / 4, 8));
                        R <= std_logic_vector(resize((resize(unsigned(p_2_0), 12) + resize(unsigned(p_2_2), 12) + resize(unsigned(p_0_0), 12) + resize(unsigned(p_0_2), 12)) / 4, 8));
                        B <= p_1_1;
                        S_next <= middle;

                    end if;

                elsif( (row_index) mod 2 = 1 and (row_index) < image_pixels - 1) then
                    if ((col_index) = 0) then
                        G <= std_logic_vector(resize((resize(unsigned(p_2_1), 12) + resize(unsigned(p_0_1), 12) + resize(unsigned(p_1_0), 12)) / 4, 8));
                        R <= p_1_1;
                        B <= std_logic_vector(resize((resize(unsigned(p_2_0), 12) + resize(unsigned(p_0_0), 12)) / 4, 8));
                        S_next <= middle; -- Stay in the first row state until the end of the row

                    elsif ((col_index) = image_pixels - 1) then
                        G <= p_1_1;
                        R <= std_logic_vector(resize((resize(unsigned(p_1_2), 12)) / 2, 8));
                        B <= std_logic_vector(resize((resize(unsigned(p_0_1), 12) + resize(unsigned(p_2_1), 12)) / 2, 8));
                        S_next <= middle; 

                    elsif ((col_index) mod 2 = 0) then
                        G <= std_logic_vector(resize((resize(unsigned(p_2_1), 12) + resize(unsigned(p_0_1), 12) + resize(unsigned(p_1_2), 12) + resize(unsigned(p_1_0), 12)) / 4, 8));
                        R <= p_1_1;
                        B <= std_logic_vector(resize((resize(unsigned(p_0_0), 12) + resize(unsigned(p_0_2), 12) + resize(unsigned(p_2_0), 12) + resize(unsigned(p_2_2), 12)) / 4, 8));
                        S_next <= middle;

                    elsif ((col_index) mod 2 = 1) then
                        G <= p_1_1;
                        R <= std_logic_vector(resize((resize(unsigned(p_1_0), 12) + resize(unsigned(p_1_2), 12)) / 2, 8));
                        B <= std_logic_vector(resize((resize(unsigned(p_0_1), 12) + resize(unsigned(p_2_1), 12)) / 2, 8));
                        S_next <= middle;

                    end if;
                
                end if;
            
            when last_row =>
                if ((col_index) = 0) then
                    G <= std_logic_vector(resize((resize(unsigned(p_1_0), 12) + resize(unsigned(p_2_1), 12)) / 4, 8));
                    R <= p_1_1;
                    B <= std_logic_vector(resize(resize(unsigned(p_2_0), 12) / 4, 8));
                    S_next <= last_row; -- Stay in the first row state until the end of the row

                elsif ((col_index) = image_pixels - 1) then
                    G <= p_1_1;
                    R <= std_logic_vector(resize((resize(unsigned(p_1_2), 12)) / 2, 8));
                    B <= std_logic_vector(resize((resize(unsigned(p_2_1), 12)) / 2, 8));
                    temp_finished <= '1';
                    S_next <= S_finish_image; 

                elsif ((col_index) mod 2 = 0) then
                    G <= std_logic_vector(resize((resize(unsigned(p_1_0), 12) + resize(unsigned(p_2_1), 12) + resize(unsigned(p_1_2), 12)) / 4, 8));
                    R <= p_1_1;
                    B <= std_logic_vector(resize((resize(unsigned(p_2_0), 12) + resize(unsigned(p_2_2), 12)) / 4, 8));
                    S_next <= last_row;

                elsif ((col_index) mod 2 = 1) then
                    G <= p_1_1;
                    R <= std_logic_vector(resize((resize(unsigned(p_1_0), 12) + resize(unsigned(p_1_2), 12)) / 2, 8));
                    B <= std_logic_vector(resize((resize(unsigned(p_2_1), 12)) / 2, 8));
                    S_next <= last_row;

                end if;
            
            when S_finish_image =>
                temp_finished <= '0';
                S_next <= S_finish_image; -- Stay in this state indefinitely after finishing the image   

        end case;
    end process;

   
    
    finished <= temp_finished; -- Output the finished signal based on the delayed version of temp_valid_in                  

end Behavioral;