library ieee;
use ieee.std_logic_1164.all;

entity UART is
	port(
-- I top-level entity:
	SW 										  : in std_logic_vector(9 downto 0); --tilvalg av baudrat
	MAX10_CLK1_50 							  : in  std_logic;                     -- clk
	KEY           							  : in  std_logic_vector(1 downto 0);  -- rst => KEY(0), btn_in => KEY(1)
	uart_rx 									  : in std_logic; --datapin til rx
	uart_tx 									  : out std_logic;
	LEDR          							  : out std_logic_vector(9 downto 0);  -- led_blink => LEDR(0)
	HEX0, HEX1, HEX2, HEX3, HEX4, HEX5 : out std_logic_vector(7 downto 0) 	-- hex0..hex5
	);
end entity UART;

architecture RTL of UART is
	 signal rx_tick, tx_baud, disp_baud    : std_logic;
    signal rx_done, tx_busy, tx_start     : std_logic;
    signal read_en, read_valid            : std_logic;
    signal rx_data, tx_data, read_data    : std_logic_vector(7 downto 0);
	 signal rst										: std_logic;
begin
-- I port map for baud_generator:
	
	rst <= not KEY(0);
	
baud_gen_inst : entity work.baud_generator
    port map (
        clk      => MAX10_CLK1_50,
        rst      => rst,
        baud_sel => SW(1 downto 0), -- SW1 og SW0 velger baudrate
        rx_tick  => rx_tick,
        tx_baud  => tx_baud,
		  disp_baud=> disp_baud
    );
	 
rx_inst : entity work.rx_modul
    port map (
        clk      			=> MAX10_CLK1_50,
        rst      			=> rst,
		  parity_control  => SW(2),
        rx_tick         => rx_tick,
        rx_in 				=> uart_rx,
		  parity_wrong 	=> open,
		  rx_data 			=> rx_data,
		  rx_done 			=> rx_done
    );
	 
tx_inst : entity work.tx_modul
		port map (
		clk 					=> MAX10_CLK1_50,
		rst					=> rst,
      parity_control    => SW(2),
		tx_baud 				=> tx_baud,
		tx_start 			=> tx_start,
		tx_in 				=> tx_data,
		tx_out 				=> uart_tx,
		tx_busy 				=> tx_busy
		);

CTRL_inst : entity work.CTRL_modul
    port map (
        clk        => MAX10_CLK1_50,
        rst        => rst,
        disp_baud  => disp_baud,
        rx_data    => rx_data,
        rx_done    => rx_done,
        tx_busy    => tx_busy,
        tx_start   => tx_start,
        tx_data    => tx_data,
        read_data  => read_data,
        read_valid => read_valid,
        read_en    => read_en,
        led_blink  => LEDR(0),
        btn_in     => KEY(1),
        hex0       => HEX0,
        hex1       => HEX1,
        hex2       => HEX2,
        hex3       => HEX3,
        hex4       => HEX4,
        hex5       => HEX5
    );

FIFO_inst : entity work.FIFO_modul 
		port map (
		clk 					=> MAX10_CLK1_50,
		rst					=> rst,
		rx_done 				=> rx_done,
		rx_data				=> rx_data,
		read_en				=> read_en,
		read_valid			=> read_valid,
		read_data			=> read_data,
		buffer_empty		=> open,
		buffer_full			=> open,
		buffer_count 		=> open
		);

end architecture RTL;