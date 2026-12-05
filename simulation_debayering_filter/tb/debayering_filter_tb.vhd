LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;
USE STD.TEXTIO.ALL;
USE IEEE.STD_LOGIC_TEXTIO.ALL;

ENTITY debayering_filter_tb IS
END ENTITY;

ARCHITECTURE testbench OF debayering_filter_tb IS

    -- Constants
    CONSTANT c_image_size : INTEGER := 32; --
    CONSTANT clk_period   : TIME := 10 ns;

    -- Signals
    SIGNAL clk            : STD_LOGIC := '0';
    SIGNAL rst_n          : STD_LOGIC := '0';
    SIGNAL pixel          : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL valid_in       : STD_LOGIC := '0';
    SIGNAL new_image      : STD_LOGIC := '0';
    SIGNAL R, G, B        : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL valid_out      : STD_LOGIC;
    SIGNAL image_finished : STD_LOGIC;

    -- File handling
    FILE input_file  : text OPEN read_mode IS "C:/Users/User/Desktop/theon/lab5/simulation/input.txt"; 
--    FILE input_file  : text OPEN read_mode IS "C:/Users/User/Desktop/theon/lab5/simulation/input_32x32_exam.txt"; 
    FILE output_file : text OPEN write_mode IS "output_rgb.txt";

BEGIN

    -- 1. DUT Instantiation
    DUT : ENTITY work.debayering_filter
        GENERIC MAP (
            image_pixels => c_image_size
        )
        PORT MAP (
            clk            => clk,
            rst_n          => rst_n,
            new_image      => new_image,
            valid_in       => valid_in,
            pixel          => pixel,
            R              => R,
            G              => G,
            B              => B,
            valid_out      => valid_out,
            image_finished => image_finished
        );

    -- 2. Clock Generator (100MHz)
    clk_process : PROCESS
    BEGIN
        clk <= '0';
        WAIT FOR clk_period/2;
        clk <= '1';
        WAIT FOR clk_period/2;
    END PROCESS;

    -- 3. Write Output to File
    write_to_file : PROCESS(clk)
        VARIABLE out_line : line;
    BEGIN
        IF rising_edge(clk) THEN
            IF valid_out = '1' THEN
                write(out_line, to_integer(unsigned(R)));
                write(out_line, string'(" "));
                write(out_line, to_integer(unsigned(G)));
                write(out_line, string'(" "));
                write(out_line, to_integer(unsigned(B)));
                writeline(output_file, out_line);
            END IF;
        END IF;
    END PROCESS;

 -- 4. Stimulus Process (με παύσεις στο valid_in όπως το AXI DMA)
    stim_proc : PROCESS
        VARIABLE line_buf    : line;
        VARIABLE int_val     : INTEGER;
        VARIABLE pixel_count : INTEGER := 0;
    BEGIN
        rst_n     <= '0';
        valid_in  <= '0';
        new_image <= '0';
        pixel     <= (OTHERS => '0');
        WAIT FOR 100 ns;

        -- Reset Sequence 
        rst_n <= '1';
        WAIT FOR 130 ns;

        WAIT UNTIL rising_edge(clk);

        new_image <= '1';
        
        WHILE NOT endfile(input_file) LOOP
            readline(input_file, line_buf);
            read(line_buf, int_val);
            
            valid_in <= '1';
            pixel    <= std_logic_vector(to_unsigned(int_val, 8));
            pixel_count := pixel_count + 1;
            
            WAIT FOR clk_period;
            new_image <= '0';

            -- Παύση 4 κύκλων κάθε 16 pixels (προσομοίωση AXI DMA bursts)
            IF (pixel_count MOD 16 = 0) AND (NOT endfile(input_file)) THEN
                valid_in <= '0';
                WAIT FOR 4 * clk_period;
            END IF;
        END LOOP;

        valid_in <= '0';
        pixel    <= (OTHERS => '0');

        REPORT "Pixels sent: " & integer'image(pixel_count) & ". Waiting for image_finished...";
        
        WAIT UNTIL rising_edge(clk) AND image_finished = '1';
        WAIT UNTIL rising_edge(clk);

        REPORT "Simulation finished successfully.";
        
        WAIT; -- Σταματάει το process για να μην ξανατρέξει από την αρχή
    END PROCESS;

END testbench;