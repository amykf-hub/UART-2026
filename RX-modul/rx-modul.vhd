library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity rx_modul is 
	port (
		clk 				: in std_logic;
		rst 				: in std_logic;
		
		parity_control	: in std_logic;
		
		rx_in 			: in std_logic;
		rx_tick 			: in std_logic;
		rx_data 			: out std_logic_vector(7 downto 0);
		rx_done 			: out std_logic;
		parity_wrong 	: out std_logic
		
	);
end entity rx_modul;

architecture RTL of rx_modul is

	type state_type is (IDLE, START, WAIT_START, SAMPLING, PARITY_CHECK, STOPP, DONE);
	signal state : state_type := IDLE;
	
	signal sample_count 	: integer range 0 to 7 := 0;
	signal bit_count 		: integer range 0 to 7 := 0;
	signal samples_reg	: std_logic_vector(7 downto 0) := (others => '0');
	signal shift_reg		: std_logic_vector(7 downto 0) := (others => '0');
	
	procedure majority_calculator(
			signal data : in std_logic_vector(7 downto 0); 
			variable flag : out std_logic
	) is
	variable counter : integer range 0 to 5;
		begin
		
			counter := 0;
				--Teller antall høye bits i punktprøve 2 til 6 (5 punktprøver)
			for i in 1 to 5 loop
				if data(i) = '1' then
					counter := counter + 1;
				end if;
			end loop; 
			
			--Sjekker om det er flest høye eller lave bits og setter majoritets_set til majoriteten
			if counter < 3 then
				flag := '0';
			else
				flag := '1';
			end if;
	end procedure majority_calculator;
		
begin
	p1_process: process(clk, rst)
	
		variable majority_set : std_logic;
		variable parity_bit_check : std_logic;
		
	begin 
	
		if rst = '0' then
			state 				<= IDLE;
			sample_count 		<= 0;
			bit_count 			<= 0;
			shift_reg 			<= (others => '0');
			samples_reg 		<= (others => '0');
			rx_done				<= '0';
			rx_data				<= (others => '0');
			majority_set		:= '0';
			
						
			parity_bit_check 	:= '0';
			parity_wrong 		<= '0';
		
		
			
		
		elsif rising_edge(clk) then
		
			rx_done <= '0';
			parity_wrong <= '0';

			if rx_tick = '1' then
			
					case state is
						when IDLE =>							
							sample_count 	<= 0;
							bit_count 		<= 0;
							
							if rx_in = '0' then 
								state <= START;
							end if;

						when START =>
							if sample_count = 3 then
								if rx_in = '0' then
									sample_count <= 0; 
									state <= WAIT_START;
								else 
									state <= IDLE;
								end if;
							else
								sample_count <= sample_count + 1;
							end if;
							
						when WAIT_START =>
							if sample_count = 3 then
									sample_count <= 0; 
									state <= SAMPLING;
							else
								sample_count <= sample_count + 1;
							end if;
							
						when SAMPLING => 
							if sample_count = 7 then
								sample_count <= 0;
								
								--Bruker procedure for å regne ut majoritet
								majority_calculator(samples_reg, majority_set);
								
								--Lagrer alle majoritetsbitene i shift_reg
								shift_reg <= majority_set & shift_reg(7 downto 1);
								
								
								if bit_count = 7 then
									bit_count <= 0;	
									if parity_control = '1' then
										state <= PARITY_CHECK;
									else
										state <= STOPP;
									end if;
								else
									bit_count <= bit_count + 1;
								end if;
							else	
								samples_reg(sample_count) <= rx_in;
								sample_count <= sample_count + 1;
							end if;
							
						when PARITY_CHECK =>
						
						--- Sampler paritetsbitten med majoritetsbeslutning
							if sample_count = 7 then
								sample_count <= 0;
																
								--Bruker procedure for å regne ut majoritet
								majority_calculator(samples_reg, majority_set);
								
								parity_bit_check := shift_reg(0)	xor shift_reg(1)
																			  xor shift_reg(2)
																			  xor shift_reg(3)
																			  xor shift_reg(4) 
																			  xor shift_reg(5)
																			  xor shift_reg(6) 
																			  xor shift_reg(7);
													
								if parity_bit_check = majority_set then
									parity_wrong <= '0';
									state <= STOPP;
								else
									parity_wrong <= '1';
									state <= IDLE;
								end if;
									
							else	
								samples_reg(sample_count) <= rx_in;
								sample_count <= sample_count + 1;
							end if;
								
						when STOPP =>
							if sample_count = 3 then
								if rx_in = '1' then
									sample_count <= 0; 
									state <= DONE;
								else 
									state <= IDLE;
								end if;
							else
								sample_count <= sample_count + 1;
							end if;
								
								
						
						when DONE =>
							rx_data <= shift_reg;						
							rx_done <= '1';
							state <= IDLE;
					end case;
			end if;
		end if;
	end process;
end architecture RTL;	