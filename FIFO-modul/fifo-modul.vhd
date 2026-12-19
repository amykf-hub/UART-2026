----Kode hentet for det meste fra https://vhdlwhiz.com/ring-buffer-fifo/

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity FIFO_modul is 
	port (
		---Burde ha minst like høy baudrate som rx_modulen
		clk 				: in std_logic;
		rst 				: in std_logic;
		
		---Write port
		rx_done	 		: in std_logic; ---write_enable
		rx_data			: in std_logic_vector(7 downto 0); ---write_data
		
		---Read port
		read_en			: in std_logic;
		read_valid		: out std_logic;
		read_data		: out std_logic_vector(7 downto 0);
		
		---Flags
		buffer_empty	: out std_logic;
		buffer_full 	: out std_logic;
		
		---Number of elements in buffer
		buffer_count	: out integer range 16 downto 0
		
	);
end entity FIFO_modul;

architecture rtl of FIFO_modul is 

	-- Array for FIFO buffer
    type t_fifo_buffer is array (0 to 16) of
        std_logic_vector(7 downto 0);
    signal fifo_buffer : t_fifo_buffer;
	 
	 ----Tellere
	 signal head : natural range 0 to 16;
	 signal tail : natural range 0 to 16;
	 
	 
	 ---Procedure som øker og resetter tellerne når de når maks
	 procedure increment_pointer(signal pointer : inout natural range 0 to 16) is
		begin
			 if pointer = 16 then
				  pointer <= 0;
			 else
				  pointer <= pointer + 1;
			 end if;
	end procedure;
	
	
begin
	buffer_empty 	<= '1' when buffer_count = 0 else '0';
	buffer_full 	<= '1' when buffer_count = 16 else '0';

	
	
	---Prosess for å oppdatere head pointer
	p_head : process(clk)
	begin 
		if rising_edge(clk) then
			if rst = '0' then 
				head <= 0;
			else
			---Sjekker om det er plass i bufferen og venter på rx done signal
				if rx_done = '1' and buffer_full = '0' then
					increment_pointer(head);
				end if;
			end if;
		end if;
	end process;
	
	
	---Prosess for å oppdatere tail pointer og read_valid
	p_tail : process(clk)
	begin
		if rising_edge(clk) then
			if rst = '0' then
				tail <= 0;
				read_valid <= '0';
			else
				read_valid <= '0';
				
				if read_en = '1' and buffer_empty = '0' then
					increment_pointer(tail);
					read_valid <= '1';
				end if;
			end if;
		end if;
	end process;
	
	
	---Prosess for å skrive til og hente fra bufferen
	p_buffer : process(clk)
	begin 
		if rising_edge(clk) then
			fifo_buffer(head) <= rx_data;
			read_data <= fifo_buffer(tail);
		end if;
	end process;
	
	
	--Prosess som oppdaterer buffer_count 
	--(teller hvor mye ulest data som finnes i bufferen)
	p_count : process(head,tail)
	begin
		if head < tail then
			buffer_count <= head + 17 - tail;
		else
			buffer_count <= head - tail;
		end if;
	end process;
end architecture;
	 
	 
	 
	 