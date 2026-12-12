library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity serial_2_parallel is
    generic (
        image_pixels : integer := 32
    );
    port (
        clk         : in  std_logic;
        rst_n       : in  std_logic;
        valid_in    : in  std_logic;    
        pixels      : in  std_logic_vector(7 downto 0);
        ready_out_in_s2p : in  std_logic;
        counter_out : out std_logic_vector(4*image_pixels-1 downto 0);
        p00, p01, p02, p10, p11, p12, p20, p21, p22 : out std_logic_vector(7 downto 0)
    );
end serial_2_parallel;

architecture Structural of serial_2_parallel is

    -- FIFO Output Signals
    signal ram_fifo_0_out : std_logic_vector(7 downto 0);
    signal ram_fifo_1_out : std_logic_vector(7 downto 0);
    signal ram_fifo_2_out : std_logic_vector(7 downto 0);

    -- DFF Chain Signals
    signal dff_out_0 : std_logic_vector(7 downto 0);
    signal dff_out_1 : std_logic_vector(7 downto 0);
    signal dff_out_2 : std_logic_vector(7 downto 0);
    signal dff_out_3 : std_logic_vector(7 downto 0);
    signal dff_out_4 : std_logic_vector(7 downto 0);
    signal dff_out_5 : std_logic_vector(7 downto 0);
    signal dff_out_6 : std_logic_vector(7 downto 0);
    signal dff_out_7 : std_logic_vector(7 downto 0);
    signal dff_out_8 : std_logic_vector(7 downto 0);

    -- Internal Control Signals
    signal RST         : std_logic := '0';
    signal counter     : integer range 0 to image_pixels*image_pixels := 0;
    signal s2p_keep_run     : integer range 0 to 3*image_pixels-1 := 0;
    signal read_en_0   : std_logic := '0';
    signal read_en_1   : std_logic := '0';
    signal read_en_2   : std_logic := '0';
    signal write_en_0  : std_logic := '0';
    signal write_en_1  : std_logic := '0';
    signal write_en_2  : std_logic := '0';
    signal s2p_keep_running_en : std_logic := '0';
    signal s2p_stop : std_logic := '0';
    signal s_en : std_logic := '0';

    COMPONENT fifo_generator_0
        PORT (
            clk   : IN  STD_LOGIC;
            rst   : IN  STD_LOGIC;
            din   : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
            wr_en : IN  STD_LOGIC;
            rd_en : IN  STD_LOGIC;
            dout  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
            full  : OUT STD_LOGIC;
            empty : OUT STD_LOGIC 
        );
    END COMPONENT;

    component d_flip_flop_generic is
        generic (
            N : integer := 8  
        );
        port (
            clk   : in  std_logic;
            reset : in  std_logic;
            en    : in std_logic;
            d     : in  std_logic_vector(N-1 downto 0);
            q     : out std_logic_vector(N-1 downto 0)
        );
    end component; 
    
    component generic_mux2to1
    generic (
        WIDTH : integer := 8 -- ?????????? ??? 8 bits
    );
    port (
        sel : in  std_logic;
        d0  : in  std_logic_vector(WIDTH-1 downto 0);
        clk : in std_logic;
        d1  : in  std_logic_vector(WIDTH-1 downto 0);
        y   : out std_logic_vector(WIDTH-1 downto 0)
    );
end component;

begin

    RST <= not(rst_n);
    counter_out <= std_logic_vector(to_unsigned(counter, counter_out'length));
    
    
    write_en_0  <= valid_in;
    read_en_0  <= '1' when (s_en = '1' and (counter >= image_pixels or s2p_keep_running_en = '1')) else '0';
    write_en_1 <= '1' when (s_en = '1' and (counter >= image_pixels + 1 or s2p_keep_running_en = '1')) else '0';
    read_en_1  <= '1' when (s_en = '1' and (counter >= 2*image_pixels or s2p_keep_running_en = '1')) else '0';
    write_en_2 <= '1' when (s_en = '1' and (counter >= 2*image_pixels + 1 or s2p_keep_running_en = '1')) else '0';
    read_en_2  <= '1' when (s_en = '1' and (counter >= 3*image_pixels or s2p_keep_running_en = '1')) else '0';

    ---------------------------------------------------------------------------
    -- FIFO AND DFF INSTANTIATIONS
    ---------------------------------------------------------------------------
    fifo_ram_0 : fifo_generator_0
        port map(
            clk   => clk,
            rst   => RST,
            din   => pixels,
            wr_en => write_en_0,
            rd_en => read_en_0,
            dout  => ram_fifo_0_out,
            full  => open,
            empty => open
        );

    dff0 : d_flip_flop_generic 
        port map(
            clk => clk, 
            reset => RST,
            en => s_en, 
            d => ram_fifo_0_out, 
            q => dff_out_0);
        
    dff1 : d_flip_flop_generic 
        port map(
            clk => clk, 
            reset => RST, 
            en => s_en,
            d => dff_out_0,      
            q => dff_out_1);
    
    dff2 : d_flip_flop_generic 
        port map(
            clk => clk, 
            reset => RST,
            en => s_en, 
            d => dff_out_1,      
            q => dff_out_2);
    
    -- ROW 1
    fifo_ram_1 : fifo_generator_0
        port map(
            clk   => clk,
            rst   => RST,
            din   => ram_fifo_0_out,
            wr_en => write_en_1,
            rd_en => read_en_1,
            dout  => ram_fifo_1_out,
            full  => open,
            empty => open
        );

    dff3 : d_flip_flop_generic 
        port map(
            clk => clk, 
            reset => RST,
            en => s_en, 
            d => ram_fifo_1_out, 
            q => dff_out_3);
        
    dff4 : d_flip_flop_generic 
        port map(
            clk => clk, 
            reset => RST,
            en => s_en, 
            d => dff_out_3,      
            q => dff_out_4);
    
    dff5 : d_flip_flop_generic 
        port map(
            clk => clk, 
            reset => RST,
            en => s_en, 
            d => dff_out_4,      
            q => dff_out_5);

    -- ROW 2
    fifo_ram_2 : fifo_generator_0
        port map(
            clk   => clk,
            rst   => RST,
            din   => ram_fifo_1_out,
            wr_en => write_en_2,
            rd_en => read_en_2,
            dout  => ram_fifo_2_out,
            full  => open,
            empty => open
        );

    dff6 : d_flip_flop_generic
        port map(
            clk => clk,
            reset => RST,
            en => s_en, 
            d => ram_fifo_2_out, 
            q => dff_out_6);
    
    dff7 : d_flip_flop_generic 
        port map(
            clk => clk, 
            reset => RST,
            en => s_en, 
            d => dff_out_6,      
            q => dff_out_7);
    
    dff8 : d_flip_flop_generic
        port map(
            clk => clk, 
            reset => RST,
            en => s_en, 
            d => dff_out_7,      
            q => dff_out_8);

    -- Final Mapping to Ports
    p00 <= dff_out_0;
    p01 <= dff_out_1;
    p02 <= dff_out_2;
    p10 <= dff_out_3;
    p11 <= dff_out_4;
    p12 <= dff_out_5;
    p20 <= dff_out_6;
    p21 <= dff_out_7;
    p22 <= dff_out_8;

   s_en <= (valid_in or s2p_keep_running_en) and ready_out_in_s2p ;
   
    process(clk, rst_n)
    begin
        if (rst_n = '0') then
            counter <= 0;
--            read_en_0 <= '0';
--            read_en_1 <= '0';
--            read_en_2 <= '0';
--            write_en_1 <= '0';
--            write_en_2 <= '0';
            s2p_stop <='0';
            s2p_keep_run <= 0;
            s2p_keep_running_en <= '0';
            

        elsif rising_edge(clk) then
            if (valid_in = '0' and s2p_keep_running_en = '0') then 
--                read_en_0 <= '0';
--                read_en_1 <= '0';
--                read_en_2 <= '0';
--                write_en_1 <= '0';
--                write_en_2 <= '0';
                s2p_keep_run <= 0;
                s2p_keep_running_en <= '0';
                
            elsif (valid_in = '1') then
                -- Default states for each pulse
--                write_en_1 <= '0';
--                write_en_2 <= '0';
--                read_en_0 <= '0';
--                read_en_1 <= '0';
--                read_en_2 <= '0';

--                -- FIFO Control based on pixel count
--                if (counter >= image_pixels-1) then
--                    read_en_0 <= '1';
--                end if;
--                if (counter >= image_pixels) then
--                    write_en_1 <= '1';
--                end if;

--                if (counter >= 2*image_pixels-1) then
--                    read_en_1 <= '1';
--                end if;
                
--                if (counter >= 2*image_pixels) then
--                    write_en_2 <= '1';
--                end if;
                
                if (counter >= 3*image_pixels - 1) then
--                    read_en_2 <= '1';
                    if (counter = image_pixels*image_pixels - 2) then
                        s2p_keep_running_en <='1';
                    end if;
                end if;
                counter <= counter + 1;
            elsif(s2p_stop = '1') then 
                counter <= 0;
--                read_en_0 <= '0';
--                read_en_1 <= '0';
--                read_en_2 <= '0';
--                write_en_1 <= '0';
--                write_en_2 <= '0';
                s2p_stop <='0';
                s2p_keep_run <= 0;
                s2p_keep_running_en <= '0';
                
            elsif (s2p_keep_running_en = '1') then 
                if (s2p_keep_run = 2*image_pixels + 2) then
                    s2p_stop <= '1';
                    
                elsif (s2p_keep_run = 2*image_pixels + 4) then
                    s2p_keep_running_en <='0';
                end if;
                s2p_keep_run <= s2p_keep_run + 1;
            

            end if;
       end if;
    end process;

end Structural;