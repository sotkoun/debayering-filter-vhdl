library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;


entity debayering_filter is
    generic (
        image_pixels : integer := 32
    );
    port (
        clk : in std_logic;
        rst_n : in std_logic;
        new_image : in std_logic;
        valid_in : in std_logic;
        ready_out : in std_logic;
        pixel : in std_logic_vector(7 downto 0);
        R, G, B : out std_logic_vector(7 downto 0);
        valid_out : out std_logic;
        image_finished : out std_logic
    );
end debayering_filter;

architecture Behavioral of debayering_filter is
   
   component serial_2_parallel
    port (
        clk : in std_logic;
        rst_n : in std_logic;
        valid_in : in std_logic;  
        ready_out_in_s2p : in std_logic;  
        pixels : in std_logic_vector(7 downto 0);
        counter_out : out std_logic_vector(4*image_pixels-1 downto 0);
        p00, p01, p02, p10, p11, p12, p20, p21, p22 : out std_logic_vector(7 downto 0)
    );
    end component;

    component control_unit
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
    end component;

    component processing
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
    end component;

    component d_flip_flop_generic is
    generic (
        N : integer := 1 
    );
    port (
        clk   : in  std_logic;
        reset : in  std_logic;
        d     : in  std_logic_vector(N-1 downto 0);
        q     : out std_logic_vector(N-1 downto 0)
    );
end component;

    signal valid_in_temp, valid_out_temp, ready_out_in_temp : std_logic := '0';
    signal t_counter : std_logic_vector((4*image_pixels)-1 downto 0) := (others => '0');
    signal t_p00, t_p01, t_p02, t_p10, t_p11, t_p12, t_p20, t_p21, t_p22 : std_logic_vector(7 downto 0);
begin

    s2p: serial_2_parallel
        port map (
            clk => clk,
            rst_n => rst_n,
            valid_in => valid_in,
            pixels => pixel,
            ready_out_in_s2p => ready_out,
            counter_out => t_counter,
            p00 => t_p00,
            p01 => t_p01,
            p02 => t_p02,
            p10 => t_p10,
            p11 => t_p11,
            p12 => t_p12,
            p20 => t_p20,
            p21 => t_p21,
            p22 => t_p22
        );

    ctrl_unit: control_unit
        generic map (
            image_pixels => image_pixels
        )
        port map (
            new_image => new_image,
            valid_in => valid_in,
            clk => clk,
            ready_out_in_cu => ready_out,
            rst_n => rst_n,
            -- valid_out => valid_out_temp,
            valid_out => valid_out,
            t_valid_in => valid_in_temp
        );

    proc: processing
        generic map (
            image_pixels => image_pixels
        )
        port map (
            clk => clk,
            rst_n => rst_n,
            ready_out_in_processing => ready_out,
            temp_valid_in => valid_in_temp,
            count => t_counter,
            p_0_0 => t_p00,
            p_0_1 => t_p01,
            p_0_2 => t_p02,
            p_1_0 => t_p10,
            p_1_1 => t_p11,
            p_1_2 => t_p12,
            p_2_0 => t_p20,
            p_2_1 => t_p21,
            p_2_2 => t_p22,
            R => R,
            G => G,
            B => B,
            finished => image_finished
        );

    -- dff: d_flip_flop_generic
    --     generic map (
    --         N => 1
    --     )
    --     port map (
    --         clk => clk,
    --         reset => not(rst_n),
    --         d(0) => valid_out_temp,
    --         q(0) => valid_out
    --     );


end Behavioral;