library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity baud_generator is

	generic (
        F_CLK    	  : integer := 50_000_000;  	-- 50 MHz systemklokke 
        OVERSAMPLE  : integer := 8;        		-- 8x oversampling
		  DISP_RATE   : integer := 2
    );
	 
	port (
		clk		: 	in std_logic;
		rst		: 	in std_logic;
		baud_sel : 	in std_logic_vector (3 downto 0); --ekstern bryter som bestemmer baudrate
		tx_baud	: 	out std_logic; 						 --baudraten sendt til tx
		rx_tick	: 	out std_logic;							 --baudraten sendt til rx
		disp_baud:  out std_logic							 --klokka til displayet
	);
end entity baud_generator;


architecture rtl of baud_generator is

    signal M 					 : integer := F_CLK / (9600 * OVERSAMPLE); 		 --Antall klokkesykluser
    signal baud_clk_counter : integer range 0 to 1000 := 0; 					 --Teller for 8x baudrate	
	 signal tx_counter       : natural range 0 to (OVERSAMPLE - 1) := 0; 	 --For å telle 8 ticks for Rx og én for Tx
	 signal disp_counter 	 : natural range 0 to F_CLK/ DISP_RATE - 1 := 0; --

begin
	process(baud_sel)
	begin
		case baud_sel is 
			when "0001" => M <= F_CLK / (OVERSAMPLE * 100000);
			when "0010" => M <= F_CLK / (OVERSAMPLE * 200000);
			when "0011" => M <= F_CLK / (OVERSAMPLE * 300000);
			when "0100" => M <= F_CLK / (OVERSAMPLE * 400000);
			when "0101" => M <= F_CLK / (OVERSAMPLE * 500000);
			when "0110" => M <= F_CLK / (OVERSAMPLE * 600000);
			when "0111" => M <= F_CLK / (OVERSAMPLE * 700000);
			when "1000" => M <= F_CLK / (OVERSAMPLE * 800000);
			when "1001" => M <= F_CLK / (OVERSAMPLE * 900000);
			when "1010" => M <= F_CLK / (OVERSAMPLE * 1000000);
			when others => M <= F_CLK / (OVERSAMPLE * 9600);
		end case;
	end process;

   process(clk, rst)
    begin
        if rst = '0' then
            baud_clk_counter	 <= 0;
				tx_counter 		 	 <= 0;
				disp_counter		 <= 0;
				rx_tick 		 		 <= '0';
				tx_baud            <= '0';
				disp_baud    		 <= '0';
				
        elsif rising_edge(clk) then
		  
		  rx_tick 	<= '0';
		  tx_baud 	<= '0';
		  disp_baud <= '0';
				
				if disp_counter = F_CLK / DISP_RATE - 1 then
					disp_counter <= 0;
					disp_baud <= '1';
				else
					disp_counter <= disp_counter + 1;
				end if;
			
            if baud_clk_counter >= M - 1 then
                baud_clk_counter <= 0;
					 rx_tick <= '1';
					 
					 if tx_counter = OVERSAMPLE - 1 then
						tx_counter <= 0;
						tx_baud <= '1';
					 else
						tx_counter <= tx_counter + 1;
                end if;
			else
					baud_clk_counter <= baud_clk_counter + 1;
			end if;
		end if;	
   end process;
end architecture rtl;
