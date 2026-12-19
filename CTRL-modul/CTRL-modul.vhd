library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity CTRL_modul is
    port (
        clk     			: in  std_logic;
        rst     			: in  std_logic;
		  
		  -----------------Baudrate_genertaor signaler----------------------
		  disp_baud			: in  std_logic;
		  		  
		  -----------------RX signaler--------------------------------------
		  rx_data 			: in std_logic_vector (7 downto 0);
		  --rx_data 			: in std_logic_vector (7 downto 0);
		  rx_done 			: in std_logic;
		  		  
		  -----------------TX signaler---------------------------------------
		  tx_busy 			: in std_logic;
		  tx_start 			: out std_logic;
		  tx_data 			: out std_logic_vector(7 downto 0);
		  		  
		  -----------------FIFO Buffer signaler------------------------------
		  read_data			: in std_logic_vector(7 downto 0);
		  
		  -----------------FIFO buffer flags---------------------------------
		  read_valid		: in std_logic;
		  read_en			: out std_logic;
		  
		 ------------------Brukergrensesnitt---------------------------------
		  led_blink 		: out std_logic; --Led som viser når data er mottat
		  btn_in 			: in std_logic; --knapp for forhåndsdefinert string
		  
		  -- --------------7-segmentdisplay----------------------------------
        hex0 : out std_logic_vector(7 downto 0);
        hex1 : out std_logic_vector(7 downto 0);
        hex2 : out std_logic_vector(7 downto 0);
        hex3 : out std_logic_vector(7 downto 0);
		  hex4 : out std_logic_vector(7 downto 0);
        hex5 : out std_logic_vector(7 downto 0)
    );
end entity CTRL_modul;


architecture rtl of CTRL_modul is

	---Signaler som benyttes i hoved prosessen
	type state_type is (IDLE, RECEIVE, LOOPBACK, SEND);
	signal state: state_type;
	
	signal ctrl_data			: std_logic_vector(7 downto 0) := (others => '0');
	
		---Flagg
	signal btn_pressed 		: std_logic;
	signal btn_prev			: std_logic;
	signal rx_done_flag 		: std_logic;
	signal rx_done_data 		: std_logic_vector(7 downto 0);
	
	---Signaler til display prosessene
	signal data_to_disp		: std_logic_vector(7 downto 0) := (others => '0');
	signal segment_display 	: std_logic_vector(7 downto 0);
	signal disp_baud_d 		: std_logic;
	signal led_flag 			: std_logic; 
	
	
	
	-- Array for sending av forhåndsbestemt streng på 8 symboler
    type t_array_disp is array (0 to 7) of
        std_logic_vector(7 downto 0); 
		  
	signal ctrl_data_send 		: t_array_disp;
	signal ctrl_data_counter 	: natural range 0 to 7 := 0;
	
	
	     -- Bitmønstre for forhåndsbestemt streng på 8 symboler
    constant symbol_0 : std_logic_vector(7 downto 0) := "01000011"; --C
    constant symbol_1 : std_logic_vector(7 downto 0) := "01101000"; --h
    constant symbol_2 : std_logic_vector(7 downto 0) := "01100101"; --e
    constant symbol_3 : std_logic_vector(7 downto 0) := "01100101"; --e
    constant symbol_4 : std_logic_vector(7 downto 0) := "01110010"; --r
    constant symbol_5 : std_logic_vector(7 downto 0) := "01110011"; --s
	 constant symbol_6 : std_logic_vector(7 downto 0) := "00111100"; --<
    constant symbol_7 : std_logic_vector(7 downto 0) := "00110011"; --3
	
		
begin

	---Bestemmer symbol som skal sendes ved knappetrykk
	 ctrl_data_send(0) <= symbol_0;
    ctrl_data_send(1) <= symbol_1;
    ctrl_data_send(2) <= symbol_2;
    ctrl_data_send(3) <= symbol_3;
    ctrl_data_send(4) <= symbol_4;
    ctrl_data_send(5) <= symbol_5;
    ctrl_data_send(6) <= symbol_6;
    ctrl_data_send(7) <= symbol_7;



	--Oversetter ASCII verdier til kode for segmentdislayet. 
	with data_to_disp select
		segment_display <= 	"11000000" when "00110000", --0
									"11111001" when "00110001", --1
									"10100100" when "00110010", --2
									"10110000" when "00110011", --3
									"10011001" when "00110100", --4
									"10010010" when "00110101", --5
									"10000010" when "00110110", --6
									"11111000" when "00110111", --7
									"10000000" when "00111000", --8
									"10010000" when "00111001", --9
									
									"10100000" when "01000001" | "01100001", --A og a
									"10000011" when "01000010" | "01100010", --B og b
									"10100111" when "01000011" | "01100011", --C og c
									"10100001" when "01000100" | "01100100", --D og d
									"10000110" when "01000101" | "01100101", --E og e
									"10001110" when "01000110" | "01100110", --F og f
									"11000010" when "01000111" | "01100111", --G og g	
									"10001011" when "01001000" | "01101000", --H og h
									"11101110" when "01001001" | "01101001", --I og i
									"11110010" when "01001010" | "01101010", --J og j
									"10001010" when "01001011" | "01101011", --K og k
									"11000111" when "01001100" | "01101100", --L og l
									"10101010" when "01001101" | "01101101", --M og m
									"10101011" when "01001110" | "01101110", --N og n
									"10100011" when "01001111" | "01101111", --O og o
									"10001100" when "01010000" | "01110000", --P og p
									"10011000" when "01010001" | "01110001", --Q og q
									"10101111" when "01010010" | "01110010", --R og r
									"11010010" when "01010011" | "01110011", --S og s
									"10000111" when "01010100" | "01110100", --T og t
									"11100011" when "01010101" | "01110101", --U og u
									"11010101" when "01010110" | "01110110", --V og v
									"10010101" when "01010111" | "01110111", --W og w
									"11101011" when "01011000" | "01111000", --X og x
									"10010001" when "01011001" | "01111001", --Y og y
									"11100100" when "01011010" | "01111010", --Z og z
									
									"11111111" when others;



	p_ctrl : process(clk,rst)
	begin 
	
		if rst = '0' then
			state 					<= IDLE;
			tx_start 				<= '0';
			tx_data 					<= (others => '0');
			ctrl_data_counter 	<= 0;
			btn_pressed 			<= '0';
			rx_done_flag 			<= '0';
			rx_done_data 			<= (others => '0');
			ctrl_data 				<= (others => '0');
			btn_prev					<= '1';
			
		elsif rising_edge(clk) then
		
			tx_start <= '0';
			btn_prev <= btn_in;
			
			--registrerer knappetrykk
			if btn_in = '0' and btn_prev = '1' then
				btn_pressed <= '1';
			end if;
			
			--registrere når ny data har ankommet
			if rx_done = '1' then
				rx_done_flag <= '1';
				rx_done_data <= rx_data;
			end if;
					
			--Går direkte til recieve dersom ny data har ankommet
			if rx_done_flag = '1' and (state = IDLE or state = SEND) then
				ctrl_data <= rx_done_data;
				state <= RECEIVE;
				if rx_done = '0' then
					rx_done_flag <= '0';
				end if;
				
			else
				case state is
					---Tilstand for IDLE 
					when IDLE =>
												
						--sender data så snart tx er ledig
						if btn_pressed = '1' and tx_busy = '0' then
							state <= SEND;
						end if;
					
					---Tilstand for mottak av data
					when RECEIVE =>
						state <= LOOPBACK;
					
					---Tilstand for loopback av mottat data
					when LOOPBACK	=>
						if tx_busy = '0' and tx_start = '0' then
							tx_data <= ctrl_data;
							tx_start <= '1';
							state <= IDLE;
						end if;
					
					---Tilstand for når data skal sendes ved knappetrykk
					when SEND =>
						
						---Venter til TX er ledig og starter sending
						if tx_busy = '0' and tx_start = '0' then
						
							tx_start <= '1';
							tx_data <= ctrl_data_send(ctrl_data_counter);
							
							---Teller om all dataen er sendt
							if ctrl_data_counter = 7 then
								btn_pressed <= '0';
								ctrl_data_counter <= 0;
								state <= IDLE;
							else
								ctrl_data_counter <= ctrl_data_counter + 1;
							end if;
						end if;
					end case;
				end if;
			end if;
	end process;

	
	---Sender lese-forespørsel hver gang displayet skal oppdateres
	read_en		 <= disp_baud;
	---Henter data fra FIFO-bufferen
	data_to_disp <= read_data;	
	
	--Prosess som leser fra FIFO-bufferen og oppdaterer displayet
	p_print : process(clk,rst)	
	begin
			
		if rst = '0' then
			disp_baud_d <= '0';
		
		
			hex0 <= "11111111";
			hex1 <= "11111111";
			hex2 <= "11111111";
			hex3 <= "11111111";
			hex4 <= "11111111";
			hex5 <= "11111111";
			
		elsif rising_edge(clk) then
			
			disp_baud_d <= disp_baud;
			
			---Oppdaterer displayet hver gang disp_baud blir høy
			if disp_baud_d = '1' then 
				
				hex0 <= hex1;
				hex1 <= hex2;
				hex2 <= hex3;
				hex3 <= hex4;
				hex4 <= hex5;
				
				---Sjekker om bufferen har valid data, altså data som ikke har blitt lest enda
				if read_valid = '1' then
					hex5 <= segment_display;
				else
					hex5 <= "11111111";
				end if;
			end if;
		end if;

	end process;
	
	
	p_led : process(clk,rst)
	begin
		if rst = '0' then
			led_blink <= '0';
			led_flag <= '0';
			
		elsif rising_edge(clk) then
			if rx_done = '1' then
				led_flag <= '1';
			end if;
			
			if disp_baud = '1' then
				if led_flag = '1' then
					led_blink <= '1';
					
					if rx_done = '0' then 
						led_flag <= '0';
					end if;
				else
					led_blink <= '0';
				end if;
			end if;
			
		end if;
	end process;

				

end architecture rtl;