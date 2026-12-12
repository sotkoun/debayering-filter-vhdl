library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity debayering_filter_ip_v1_0_S00_AXIS is
	generic (
		-- Users to add parameters here

		-- User parameters ends
		-- Do not modify the parameters beyond this line

		-- AXI4Stream sink: Data Width
--		C_S_AXIS_TDATA_WIDTH	: integer	:= 32
        C_S_AXIS_TDATA_WIDTH	: integer	:= 8
	);
	port (
		-- Users to add ports here
         -- to filter
        pixel          : out std_logic_vector(7 downto 0);
        valid_in       : out std_logic;
        new_image      : out std_logic;
		-- User ports ends
		
		-- Do not modify the ports beyond this line
		
        -- AXI4-Stream Slave
		-- AXI4Stream sink: Clock
		S_AXIS_ACLK	: in std_logic;
		-- AXI4Stream sink: Reset
		S_AXIS_ARESETN	: in std_logic;
		-- Ready to accept data in
		S_AXIS_TREADY	: out std_logic;
		-- Data in
		S_AXIS_TDATA	: in std_logic_vector(C_S_AXIS_TDATA_WIDTH-1 downto 0);
		-- Byte qualifier
		S_AXIS_TSTRB	: in std_logic_vector((C_S_AXIS_TDATA_WIDTH/8)-1 downto 0);
		-- Indicates boundary of last packet
		S_AXIS_TLAST	: in std_logic;
		-- Data is in valid
		S_AXIS_TVALID	: in std_logic;
		
		
		
		m00_axis_tready_in : in std_logic
	);
end debayering_filter_ip_v1_0_S00_AXIS;

architecture arch_imp of debayering_filter_ip_v1_0_S00_AXIS is
	-- function called clogb2 that returns an integer which has the 
	-- value of the ceiling of the log base 2.
	function clogb2 (bit_depth : integer) return integer is 
	variable depth  : integer := bit_depth;
	  begin
	    if (depth = 0) then
	      return(0);
	    else
	      for clogb2 in 1 to bit_depth loop  -- Works for up to 32 bit integers
	        if(depth <= 1) then 
	          return(clogb2);      
	        else
	          depth := depth / 2;
	        end if;
	      end loop;
	    end if;
	end;    

	-- Total number of input data.
	constant NUMBER_OF_INPUT_WORDS  : integer := 8;
	-- bit_num gives the minimum number of bits needed to address 'NUMBER_OF_INPUT_WORDS' size of FIFO.
	constant bit_num  : integer := clogb2(NUMBER_OF_INPUT_WORDS-1);
	-- Define the states of state machine
	-- The control state machine oversees the writing of input streaming data to the FIFO,
	-- and outputs the streaming data from the FIFO
	type state is ( IDLE,        -- This is the initial/idle state 
	                WRITE_FIFO); -- In this state FIFO is written with the
	                             -- input stream data S_AXIS_TDATA 
	signal axis_tready	: std_logic;
	-- State variable
	signal  mst_exec_state : state;  
	-- FIFO implementation signals
	signal  byte_index : integer;    
	-- FIFO write enable
	signal fifo_wren : std_logic;
	-- FIFO full flag
	signal fifo_full_flag : std_logic;
	-- FIFO write pointer
	signal write_pointer : integer range 0 to bit_num-1 ;
	-- sink has accepted all the streaming data and stored in FIFO
	signal writes_done : std_logic;
	signal first_beat : std_logic := '1'; -- our signal for the first valid packet
	signal temp_first_beat : std_logic := '0'; -- our signal for the first valid packet
	signal one_more_cc : std_logic := '0';
	
	-- Πρόσθεσε αυτόν τον μετρητή στα signals του S00_AXIS.vhd:
    signal pixel_cnt : integer range 0 to 1024 := 0;
	type BYTE_FIFO_TYPE is array (0 to (NUMBER_OF_INPUT_WORDS-1)) of std_logic_vector(7 downto 0);
begin
	-- I/O Connections assignments

	S_AXIS_TREADY	<= axis_tready;
	-- Control state machine implementation
	process(S_AXIS_ACLK)
	begin
	  if (rising_edge (S_AXIS_ACLK)) then
	    if(S_AXIS_ARESETN = '0') then
	      -- Synchronous reset (active low)
	      mst_exec_state      <= IDLE;
	    else
	      case (mst_exec_state) is
	        when IDLE     => 
	          -- The sink starts accepting tdata when 
	          -- there tvalid is asserted to mark the
	          -- presence of valid streaming data 
	          if (S_AXIS_TVALID = '1')then
	            mst_exec_state <= WRITE_FIFO;
	          else
	            mst_exec_state <= IDLE;
	          end if;
	      
	        when WRITE_FIFO => 
	          -- When the sink has accepted all the streaming input data,
	          -- the interface swiches functionality to a streaming master
	          if (writes_done = '1') then
	            mst_exec_state <= IDLE;
	          else
	            -- The sink accepts and stores tdata 
	            -- into FIFO
	            mst_exec_state <= WRITE_FIFO;
	          end if;
	        
	        when others    => 
	          mst_exec_state <= IDLE;
	        
	      end case;
	    end if;  
	  end if;
	end process;
	-- AXI Streaming Sink 
	-- 
	-- The example design sink is always ready to accept the S_AXIS_TDATA  until
	-- the FIFO is not filled with NUMBER_OF_INPUT_WORDS number of input words.
--	axis_tready <= '1' when ((mst_exec_state = WRITE_FIFO) and (write_pointer <= NUMBER_OF_INPUT_WORDS-1)) else '0';
   axis_tready <= m00_axis_tready_in;
   
	process(S_AXIS_ACLK)
	begin
	  if (rising_edge (S_AXIS_ACLK)) then
	    if(S_AXIS_ARESETN = '0') then
	      write_pointer <= 0;
	      writes_done <= '0';
	    else
	      if (write_pointer <= NUMBER_OF_INPUT_WORDS-1) then
	        if (fifo_wren = '1') then
	          -- write pointer is incremented after every write to the FIFO
	          -- when FIFO write signal is enabled.
	          write_pointer <= write_pointer + 1;
	          writes_done <= '0';
	        end if;
	        if ((write_pointer = NUMBER_OF_INPUT_WORDS-1) or S_AXIS_TLAST = '1') then
	          -- reads_done is asserted when NUMBER_OF_INPUT_WORDS numbers of streaming data 
	          -- has been written to the FIFO which is also marked by S_AXIS_TLAST(kept for optional usage).
	          writes_done <= '1';
	        end if;
	      end  if;
	    end if;
	  end if;
	end process;

	-- FIFO write enable generation
--	fifo_wren <= S_AXIS_TVALID and axis_tready;  WE DO NOT USE PROTOTYPE'S FIFO
    fifo_wren <= '0';
	-- FIFO Implementation
	 FIFO_GEN: for byte_index in 0 to (C_S_AXIS_TDATA_WIDTH/8-1) generate

	 signal stream_data_fifo : BYTE_FIFO_TYPE;
	 begin   
	  -- Streaming input data is stored in FIFO
	  process(S_AXIS_ACLK)
	  begin
	    if (rising_edge (S_AXIS_ACLK)) then
	      if (fifo_wren = '1') then
	        stream_data_fifo(write_pointer) <= S_AXIS_TDATA((byte_index*8+7) downto (byte_index*8));
	      end if;  
	    end  if;
	  end process;

	end generate FIFO_GEN;

	-- Add user logic here
    pixel     <= S_AXIS_TDATA(7 downto 0);
	valid_in  <= S_AXIS_TVALID and axis_tready ;


--	process(S_AXIS_ACLK)
--	begin
--	  if (rising_edge (S_AXIS_ACLK)) then
--	    if (S_AXIS_ARESETN = '0') then
--	      first_beat <= '1';
--	      one_more_cc<='0';
--	    elsif ((S_AXIS_TVALID and axis_tready) = '1' or one_more_cc = '1') then   
--	      if (S_AXIS_TLAST = '1') then
--	        one_more_cc <= '1'; 
--	      else
--	        one_more_cc <= '0'; 
--	      end if;
--	      if (one_more_cc = '1') then
--	        first_beat <= '1';
--	      else
--	        first_beat <= '0';
--	      end if;
--	    end if;
--	  end if;
--	end process;
    
 process(S_AXIS_ACLK)
    begin
      if (rising_edge(S_AXIS_ACLK)) then
        if (S_AXIS_ARESETN = '0') then
          pixel_cnt <= 0;
        elsif (S_AXIS_TVALID = '1' and axis_tready = '1') then
          if (pixel_cnt = 1024) then
            pixel_cnt <= 0; 
          else
            pixel_cnt <= pixel_cnt + 1;
          end if;
        end if;
      end if;
end process;

    new_image <= '1' when (S_AXIS_TVALID = '1' and axis_tready = '1' and pixel_cnt = 1) else '0';
	-- User logic ends

end arch_imp;
