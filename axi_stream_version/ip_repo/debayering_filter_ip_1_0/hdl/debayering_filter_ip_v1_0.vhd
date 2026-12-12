library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity debayering_filter_ip_v1_0 is
	generic (
		-- Users to add parameters here
        IMAGE_PIXELS : integer := 32;
		-- User parameters ends
		-- Do not modify the parameters beyond this line


		-- Parameters of Axi Slave Bus Interface S00_AXIS
--		C_S00_AXIS_TDATA_WIDTH	: integer	:= 32;
		C_S00_AXIS_TDATA_WIDTH	: integer	:= 8;      
		-- Parameters of Axi Master Bus Interface M00_AXIS
		C_M00_AXIS_TDATA_WIDTH	: integer	:= 32;
		C_M00_AXIS_START_COUNT	: integer	:= 32
	);
	port (
		-- Users to add ports here
        
		-- User ports ends
		-- Do not modify the ports beyond this line


		-- Ports of Axi Slave Bus Interface S00_AXIS
		s00_axis_aclk	: in std_logic;
		s00_axis_aresetn	: in std_logic;
		s00_axis_tready	: out std_logic;
		s00_axis_tdata	: in std_logic_vector(C_S00_AXIS_TDATA_WIDTH-1 downto 0);
		s00_axis_tstrb	: in std_logic_vector((C_S00_AXIS_TDATA_WIDTH/8)-1 downto 0);
		s00_axis_tlast	: in std_logic;
		s00_axis_tvalid	: in std_logic;

		-- Ports of Axi Master Bus Interface M00_AXIS
		m00_axis_aclk	: in std_logic;
		m00_axis_aresetn	: in std_logic;
		m00_axis_tvalid	: out std_logic;
		m00_axis_tdata	: out std_logic_vector(C_M00_AXIS_TDATA_WIDTH-1 downto 0);
		m00_axis_tstrb	: out std_logic_vector((C_M00_AXIS_TDATA_WIDTH/8)-1 downto 0);
		m00_axis_tlast	: out std_logic;
		m00_axis_tready	: in std_logic
	);
end debayering_filter_ip_v1_0;

architecture arch_imp of debayering_filter_ip_v1_0 is
	
	component debayering_filter is
		generic (
		image_pixels	: integer	:= 32
		);
		port (
		clk		: in std_logic;
		rst_n		: in std_logic;
		new_image	: in std_logic;
		valid_in	: in std_logic;
		pixel		: in std_logic_vector(7 downto 0);
		ready_out   : in std_logic;
		R, G, B		: out std_logic_vector(7 downto 0);
		valid_out	: out std_logic;
		image_finished	: out std_logic
		);
	end component debayering_filter;
	-- component declaration
	component debayering_filter_ip_v1_0_S00_AXIS is
		generic (
		C_S_AXIS_TDATA_WIDTH	: integer	:= 8
		);
		port (
		S_AXIS_ACLK	: in std_logic;
		S_AXIS_ARESETN	: in std_logic;
		S_AXIS_TREADY	: out std_logic;
		S_AXIS_TDATA	: in std_logic_vector(C_S_AXIS_TDATA_WIDTH-1 downto 0);
		S_AXIS_TSTRB	: in std_logic_vector((C_S_AXIS_TDATA_WIDTH/8)-1 downto 0);
		S_AXIS_TLAST	: in std_logic;
		S_AXIS_TVALID	: in std_logic;
		m00_axis_tready_in : in std_logic;
		pixel		: out std_logic_vector(7 downto 0);
		valid_in	: out std_logic;
		new_image	: out std_logic
		);
	end component debayering_filter_ip_v1_0_S00_AXIS;

	component debayering_filter_ip_v1_0_M00_AXIS is
		generic (
		C_M_AXIS_TDATA_WIDTH	: integer	:= 32;
		C_M_START_COUNT	: integer	:= 32
		);
		port (
		M_AXIS_ACLK	: in std_logic;
		M_AXIS_ARESETN	: in std_logic;
		M_AXIS_TVALID	: out std_logic;
		M_AXIS_TDATA	: out std_logic_vector(C_M_AXIS_TDATA_WIDTH-1 downto 0);
		M_AXIS_TSTRB	: out std_logic_vector((C_M_AXIS_TDATA_WIDTH/8)-1 downto 0);
		M_AXIS_TLAST	: out std_logic;
		m00_axis_tready_out : out std_logic;
		M_AXIS_TREADY	: in std_logic;
		R, G, B		: in std_logic_vector(7 downto 0);
		valid_out	: in std_logic;
		image_finished	: in std_logic
		);
	end component debayering_filter_ip_v1_0_M00_AXIS;

	signal pixel_s : std_logic_vector(7 downto 0);
	signal r_s, g_s, b_s : std_logic_vector(7 downto 0);
	signal valid_in_s, new_image_s, valid_out_s, finished_s : std_logic;
	signal m00_axis_tready_in_temp : std_logic;
	
begin

-- Instantiation of Axi Bus Interface S00_AXIS
debayering_filter_ip_v1_0_S00_AXIS_inst : debayering_filter_ip_v1_0_S00_AXIS
	generic map (
		C_S_AXIS_TDATA_WIDTH	=> C_S00_AXIS_TDATA_WIDTH
	)
	port map (
		S_AXIS_ACLK	=> s00_axis_aclk,
		S_AXIS_ARESETN	=> s00_axis_aresetn,
		S_AXIS_TREADY	=> s00_axis_tready,
		S_AXIS_TDATA	=> s00_axis_tdata,
		S_AXIS_TSTRB	=> s00_axis_tstrb,
		S_AXIS_TLAST	=> s00_axis_tlast,
		S_AXIS_TVALID	=> s00_axis_tvalid,       
		m00_axis_tready_in => m00_axis_tready_in_temp,
		pixel		=> pixel_s,
		valid_in	=> valid_in_s,
		new_image	=> new_image_s
	);

-- Instantiation of Axi Bus Interface M00_AXIS
debayering_filter_ip_v1_0_M00_AXIS_inst : debayering_filter_ip_v1_0_M00_AXIS
	generic map (
		C_M_AXIS_TDATA_WIDTH	=> C_M00_AXIS_TDATA_WIDTH,
		C_M_START_COUNT	=> C_M00_AXIS_START_COUNT
	)
	port map (
		M_AXIS_ACLK	=> m00_axis_aclk,
		M_AXIS_ARESETN	=> m00_axis_aresetn,
		M_AXIS_TVALID	=> m00_axis_tvalid,
		M_AXIS_TDATA	=> m00_axis_tdata,
		M_AXIS_TSTRB	=> m00_axis_tstrb,
		M_AXIS_TLAST	=> m00_axis_tlast,
		M_AXIS_TREADY	=> m00_axis_tready,       -- πρόσθεσε κόμμα εδώ
		R		=> r_s,
		G		=> g_s,
		B		=> b_s,
		valid_out	=> valid_out_s,
		image_finished	=> finished_s,
		m00_axis_tready_out => m00_axis_tready_in_temp
		
	);
	
	

	-- Add user logic here
	filter_inst : debayering_filter
		generic map ( image_pixels => IMAGE_PIXELS )
		port map (
			clk            => s00_axis_aclk,
			rst_n          => s00_axis_aresetn,
			new_image      => new_image_s,
			valid_in       => valid_in_s,
			ready_out      => m00_axis_tready_in_temp, 
			pixel          => pixel_s,
			R              => r_s,
			G              => g_s,
			B              => b_s,
			valid_out      => valid_out_s,
			image_finished => finished_s );
	-- User logic ends

end arch_imp;
