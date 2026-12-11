
---------------------------------------------------------------------------------
-- Testbench of CTRL modul
---------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity CTRL_modul_tb is
end CTRL_modul_tb;

architecture SimulationModel of CTRL_modul_tb is

   -----------------------------------------------------------------------------
   -- Constant declaration
   -----------------------------------------------------------------------------
   constant c_ClkPer : time := 20 ns; -- 50 MHz

   -- Forventet streng ved knappetrykk
   type t_string_data is array (0 to 7) of
      std_logic_vector(7 downto 0);

   constant c_string : t_string_data := (
      x"43", -- C
      x"68", -- h
      x"65", -- e
      x"65", -- e
      x"72", -- r
      x"73", -- s
      x"3C", -- <
      x"33"  -- 3
   );

   -----------------------------------------------------------------------------
   -- Signal declaration
   -----------------------------------------------------------------------------

   -- Klokke og reset
   signal clk : std_logic := '0';
   signal rst : std_logic := '0';

   -- Signal fra baud_generator
   signal disp_baud : std_logic := '0';

   -- Signaler fra RX
   signal rx_data : std_logic_vector(7 downto 0) := (others => '0');
   signal rx_done : std_logic := '0';

   -- Signaler til og fra TX
   signal tx_busy  : std_logic := '0';
   signal tx_start : std_logic;
   signal tx_data  : std_logic_vector(7 downto 0);

   -- Signaler til og fra FIFO
   signal read_data  : std_logic_vector(7 downto 0) := (others => '0');
   signal read_valid : std_logic := '0';
   signal read_en    : std_logic;

   -- Brukergrensesnitt
   signal led_blink : std_logic;
   signal btn_in    : std_logic := '0';

   -- 7-segmentdisplay
   signal hex0 : std_logic_vector(7 downto 0);
   signal hex1 : std_logic_vector(7 downto 0);
   signal hex2 : std_logic_vector(7 downto 0);
   signal hex3 : std_logic_vector(7 downto 0);
   signal hex4 : std_logic_vector(7 downto 0);
   signal hex5 : std_logic_vector(7 downto 0);

begin

   -----------------------------------------------------------------------------
   -- Component instantiation
   -----------------------------------------------------------------------------

   ctrl_init : entity work.CTRL_modul
      port map (
         clk        => clk,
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

         led_blink  => led_blink,
         btn_in     => btn_in,

         hex0       => hex0,
         hex1       => hex1,
         hex2       => hex2,
         hex3       => hex3,
         hex4       => hex4,
         hex5       => hex5
      );

   -----------------------------------------------------------------------------
   -- Klokke
   -----------------------------------------------------------------------------

   p_clk : process is
   begin
      clk <= '0';
      wait for c_ClkPer/2;
      clk <= '1';
      wait for c_ClkPer/2;
   end process p_clk;

   -----------------------------------------------------------------------------
   -- Reset
   -----------------------------------------------------------------------------

   p_rst : process is
   begin
      rst <= '0';
      wait for 2.2*c_ClkPer;
      rst <= '1';
      wait;
   end process p_rst;

   -----------------------------------------------------------------------------
   -- Hovedprosess
   -----------------------------------------------------------------------------

   p_main : process

      --------------------------------------------------------------------------
      -- Prosedyre som simulerer mottak av en byte fra RX
      --------------------------------------------------------------------------

      procedure receive_byte(
         data_byte : std_logic_vector(7 downto 0)
      ) is
      begin
         wait until falling_edge(clk);

         rx_data <= data_byte;
         rx_done <= '1';

         wait for c_ClkPer;

         rx_done <= '0';

      end procedure receive_byte;


      --------------------------------------------------------------------------
      -- Prosedyre som simulerer knappetrykk
      --------------------------------------------------------------------------

      procedure press_button is
      begin
         wait until falling_edge(clk);

         btn_in <= '1';

         wait for c_ClkPer;

         btn_in <= '0';

      end procedure press_button;


      --------------------------------------------------------------------------
      -- Prosedyre som kontrollerer data sendt til TX
      --------------------------------------------------------------------------

      procedure check_tx(
         expected_data : std_logic_vector(7 downto 0)
      ) is
      begin

         -- Venter paa at CTRL starter sending
         wait until tx_start = '1' for 20*c_ClkPer;

         assert tx_start = '1'
            report "Timeout: CTRL startet ikke sending!"
            severity failure;

         -- Kontrollerer data sendt til TX
         assert tx_data = expected_data
            report "Feil data sendt til TX!"
            severity failure;

         -- Simulerer at TX mottar tx_start
         wait until rising_edge(clk);

         tx_busy <= '1';

         wait for 1 ns;

         -- Kontrollerer at tx_start kun er en puls
         assert tx_start = '0'
            report "tx_start varer mer enn en klokkesyklus!"
            severity failure;

      end procedure check_tx;


      --------------------------------------------------------------------------
      -- Prosedyre som simulerer at TX blir ferdig
      --------------------------------------------------------------------------

      procedure finish_tx is
      begin

         -- Simulerer tiden TX bruker paa sending
         wait for 10*c_ClkPer;

         wait until falling_edge(clk);

         tx_busy <= '0';

      end procedure finish_tx;


      --------------------------------------------------------------------------
      -- Prosedyre som kontrollerer at CTRL ikke starter sending
      --------------------------------------------------------------------------

      procedure check_no_tx(
         number_of_cycles : positive
      ) is
      begin
         for i in 1 to number_of_cycles loop

            wait until rising_edge(clk);
            wait for 1 ns;

            assert tx_start = '0'
               report "Uventet sending fra CTRL!"
               severity failure;

         end loop;

      end procedure check_no_tx;


      --------------------------------------------------------------------------
      -- Prosedyre som simulerer display-tick og respons fra FIFO
      --------------------------------------------------------------------------

      procedure display_tick(
         data_byte  : std_logic_vector(7 downto 0);
         valid_data : std_logic
      ) is
      begin
         wait until falling_edge(clk);

         disp_baud <= '1';

         wait for 1 ns;

         -- Kontrollerer at CTRL sender leseforespoersel
         assert read_en = '1'
            report "read_en ble ikke aktivert!"
            severity failure;

         -- Simulerer registrert respons fra FIFO
         wait until rising_edge(clk);

         read_data  <= data_byte;
         read_valid <= valid_data;

         wait until falling_edge(clk);

         disp_baud <= '0';

         -- CTRL oppdaterer displayet paa neste klokkeflanke
         wait until rising_edge(clk);

         read_valid <= '0';

         wait for 1 ns;

         assert read_en = '0'
            report "read_en ble ikke deaktivert!"
            severity failure;

      end procedure display_tick;


   begin

      wait until rst = '1';
      wait for 100 ns;

      --------------------------------------------------------------------------
      -- TEST 1: Reset
      --------------------------------------------------------------------------

      report "TEST 1: Reset";

      assert tx_start = '0'
         report "tx_start er ikke null etter reset!"
         severity failure;

      assert tx_data = x"00"
         report "tx_data er ikke null etter reset!"
         severity failure;

      assert led_blink = '0'
         report "LED er ikke av etter reset!"
         severity failure;

      assert hex0 = x"FF" and
             hex1 = x"FF" and
             hex2 = x"FF" and
             hex3 = x"FF" and
             hex4 = x"FF" and
             hex5 = x"FF"
         report "Displayet er ikke blankt etter reset!"
         severity failure;


      --------------------------------------------------------------------------
      -- TEST 2: Vanlig loopback
      --------------------------------------------------------------------------

      report "TEST 2: Loopback";

      receive_byte(x"41"); -- A

      check_tx(x"41");
      finish_tx;

      check_no_tx(5);


      --------------------------------------------------------------------------
      -- TEST 3: Loopback mens TX er opptatt
      --------------------------------------------------------------------------

      report "TEST 3: Loopback mens TX er opptatt";

      tx_busy <= '1';

      receive_byte(x"42"); -- B

      check_no_tx(10);

      wait until falling_edge(clk);

      tx_busy <= '0';

      check_tx(x"42");
      finish_tx;

      check_no_tx(5);


      --------------------------------------------------------------------------
      -- TEST 4: Sending av forhaandsdefinert streng
      --------------------------------------------------------------------------

      report "TEST 4: Sending av Cheers<3";

      press_button;

      for i in 0 to 7 loop

         check_tx(c_string(i));
         finish_tx;

      end loop;

      check_no_tx(10);


      --------------------------------------------------------------------------
      -- TEST 5: Knappen holdes inne
      --------------------------------------------------------------------------

      report "TEST 5: Knappen holdes inne";

      wait until falling_edge(clk);

      btn_in <= '1';

      for i in 0 to 7 loop

         check_tx(c_string(i));
         finish_tx;

      end loop;

      -- Skal ikke starte en ny streng selv om knappen er hoey
      check_no_tx(20);

      wait until falling_edge(clk);

      btn_in <= '0';

      check_no_tx(5);


      --------------------------------------------------------------------------
      -- TEST 6: Loopback under sending av streng
      --------------------------------------------------------------------------

      report "TEST 6: Loopback under sending av streng";

      press_button;

      -- Sender de to foerste tegnene
      check_tx(c_string(0)); -- C
      finish_tx;

      check_tx(c_string(1)); -- h

      -- Mottar X mens TX fortsatt sender h
      receive_byte(x"58"); -- X

      -- Kontrollerer at CTRL venter paa TX
      check_no_tx(5);

      finish_tx;

      -- Loopback skal prioriteres
      check_tx(x"58");
      finish_tx;

      -- Fortsetter der strengen ble avbrutt
      for i in 2 to 7 loop

         check_tx(c_string(i));
         finish_tx;

      end loop;

      check_no_tx(10);


      --------------------------------------------------------------------------
      -- TEST 7: Oppdatering av display
      --------------------------------------------------------------------------

      report "TEST 7: Oppdatering av display";

      display_tick(x"41", '1'); -- A

      assert hex5 = "10100000"
         report "Feil segmentkode for A!"
         severity failure;

      assert hex4 = x"FF"
         report "hex4 skal fortsatt vaere blank!"
         severity failure;


      --------------------------------------------------------------------------
      -- TEST 8: Forskyvning av display
      --------------------------------------------------------------------------

      report "TEST 8: Forskyvning av display";

      display_tick(x"42", '1'); -- B

      assert hex5 = "10000011"
         report "Feil segmentkode for B!"
         severity failure;

      assert hex4 = "10100000"
         report "A ble ikke flyttet til hex4!"
         severity failure;

      display_tick(x"43", '1'); -- C

      assert hex5 = "10100111"
         report "Feil segmentkode for C!"
         severity failure;

      assert hex4 = "10000011"
         report "B ble ikke flyttet til hex4!"
         severity failure;

      assert hex3 = "10100000"
         report "A ble ikke flyttet til hex3!"
         severity failure;


      --------------------------------------------------------------------------
      -- TEST 9: Oppdatering av display med tom FIFO
      --------------------------------------------------------------------------

      report "TEST 9: Tom FIFO";

      display_tick(x"00", '0');

      assert hex5 = x"FF"
         report "hex5 skal vaere blank ved tom FIFO!"
         severity failure;

      assert hex4 = "10100111"
         report "C ble ikke flyttet til hex4!"
         severity failure;

      assert hex3 = "10000011"
         report "B ble ikke flyttet til hex3!"
         severity failure;

      assert hex2 = "10100000"
         report "A ble ikke flyttet til hex2!"
         severity failure;


      --------------------------------------------------------------------------
      -- TEST 10: Toemmer displayet
      --------------------------------------------------------------------------

      report "TEST 10: Toemmer displayet";

      for i in 1 to 6 loop

         display_tick(x"00", '0');

      end loop;

      assert hex0 = x"FF" and
             hex1 = x"FF" and
             hex2 = x"FF" and
             hex3 = x"FF" and
             hex4 = x"FF" and
             hex5 = x"FF"
         report "Displayet ble ikke toemt!"
         severity failure;


      --------------------------------------------------------------------------
      -- TEST 11: LED-indikasjon
      --------------------------------------------------------------------------

      report "TEST 11: LED-indikasjon";

      assert led_blink = '0'
         report "LED skal vaere av foer mottak!"
         severity failure;

      receive_byte(x"44"); -- D

      check_tx(x"44");
      finish_tx;

      -- LED skal ikke tennes foer disp_baud
      assert led_blink = '0'
         report "LED ble tent foer disp_baud!"
         severity failure;

      display_tick(x"00", '0');

      assert led_blink = '1'
         report "LED ble ikke tent etter mottak!"
         severity failure;

      wait for 10*c_ClkPer;

      assert led_blink = '1'
         report "LED ble slukket for tidlig!"
         severity failure;

      -- Neste display-tick uten nytt mottak
      display_tick(x"00", '0');

      assert led_blink = '0'
         report "LED ble ikke slukket!"
         severity failure;


      --------------------------------------------------------------------------
      -- Simulering ferdig
      --------------------------------------------------------------------------

      wait for 100 ns;

      report "Alle tester av CTRL er gjennomfoert!"
         severity note;

      std.env.stop(0);
      wait;

   end process p_main;

end architecture SimulationModel;
