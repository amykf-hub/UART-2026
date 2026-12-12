
---------------------------------------------------------------------------------
-- Testbench of FIFO modul
---------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity FIFO_modul_tb is
end FIFO_modul_tb;

architecture SimulationModel of FIFO_modul_tb is

   -----------------------------------------------------------------------------
   -- Constant declaration
   -----------------------------------------------------------------------------
   constant c_ClkPer : time := 20 ns; -- 50 MHz

   -----------------------------------------------------------------------------
   -- Signal declaration
   -----------------------------------------------------------------------------

   -- Signal for klokke og reset
   signal clk : std_logic := '0';
   signal rst : std_logic := '0';

   -- Write port
   signal rx_done : std_logic := '0';
   signal rx_data : std_logic_vector(7 downto 0) := (others => '0');

   -- Read port
   signal read_en    : std_logic := '0';
   signal read_valid : std_logic;
   signal read_data  : std_logic_vector(7 downto 0);

   -- FIFO flags
   signal buffer_empty : std_logic;
   signal buffer_full  : std_logic;
   signal buffer_count : integer range 16 downto 0;

begin

   -----------------------------------------------------------------------------
   -- Component instantiation
   -----------------------------------------------------------------------------

   fifo_init : entity work.FIFO_modul
      port map (
         clk          => clk,
         rst          => rst,
         rx_done      => rx_done,
         rx_data      => rx_data,
         read_en      => read_en,
         read_valid   => read_valid,
         read_data    => read_data,
         buffer_empty => buffer_empty,
         buffer_full  => buffer_full,
         buffer_count => buffer_count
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

      -- Prosedyre for aa skrive en byte til FIFO
      procedure write_fifo(
         data_byte : std_logic_vector(7 downto 0)
      ) is
      begin
         wait until falling_edge(clk);

         rx_data <= data_byte;
         rx_done <= '1';

         wait until rising_edge(clk);
         wait for 1 ns;

         rx_done <= '0';
      end procedure write_fifo;


      -- Prosedyre for aa lese en byte fra FIFO
      procedure read_fifo(
         expected_data  : std_logic_vector(7 downto 0);
         expected_valid : std_logic := '1'
      ) is
      begin
         wait until falling_edge(clk);

         read_en <= '1';

         wait until rising_edge(clk);
         wait for 1 ns;

         read_en <= '0';

         -- Sjekker om data er gyldig
         assert read_valid = expected_valid
            report "Feil verdi paa read_valid!"
            severity error;

         -- Sjekker mottatt data dersom den skal vaere gyldig
         if expected_valid = '1' then
            assert read_data = expected_data
               report "Feil data lest fra FIFO!"
               severity error;
         end if;

      end procedure read_fifo;


   begin

      wait until rst = '1';
      wait for 100 ns;

      --------------------------------------------------------------------------
      -- TEST 1: Reset
      --------------------------------------------------------------------------

      report "TEST 1: Reset";

      assert buffer_empty = '1'
         report "FIFO er ikke tom etter reset!"
         severity error;

      assert buffer_full = '0'
         report "FIFO er full etter reset!"
         severity error;

      assert buffer_count = 0
         report "Feil buffer_count etter reset!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 2: Skriver tre bytes til FIFO
      --------------------------------------------------------------------------

      report "TEST 2: Skriving til FIFO";

      write_fifo(x"41"); -- ASCII A
      write_fifo(x"42"); -- ASCII B
      write_fifo(x"43"); -- ASCII C

      assert buffer_count = 3
         report "FIFO skal inneholde tre bytes!"
         severity error;

      assert buffer_empty = '0'
         report "FIFO skal ikke vaere tom!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 3: Leser tre bytes fra FIFO
      --------------------------------------------------------------------------

      report "TEST 3: Lesing fra FIFO";

      read_fifo(x"41");
      read_fifo(x"42");
      read_fifo(x"43");

      assert buffer_count = 0
         report "FIFO skal inneholde null bytes!"
         severity error;

      assert buffer_empty = '1'
         report "FIFO skal vaere tom!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 4: Leser fra tom FIFO
      --------------------------------------------------------------------------

      report "TEST 4: Lesing fra tom FIFO";

      read_fifo(x"00", '0');

      assert buffer_count = 0
         report "Buffer_count endret seg ved lesing fra tom FIFO!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 5: Fyller FIFO med 16 bytes
      --------------------------------------------------------------------------

      report "TEST 5: Fyller FIFO";

      for i in 0 to 15 loop
         write_fifo(std_logic_vector(to_unsigned(i, 8)));
      end loop;

      assert buffer_count = 16
         report "FIFO skal inneholde 16 bytes!"
         severity error;

      assert buffer_full = '1'
         report "FIFO skal vaere full!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 6: Forsoker aa skrive til full FIFO
      --------------------------------------------------------------------------

      report "TEST 6: Skriving til full FIFO";

      write_fifo(x"FF");
      write_fifo(x"AA");

      assert buffer_count = 16
         report "Buffer_count endret seg ved skriving til full FIFO!"
         severity error;

      assert buffer_full = '1'
         report "FIFO skal fortsatt vaere full!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 7: Tommer FIFO og kontrollerer at data er bevart
      --------------------------------------------------------------------------

      report "TEST 7: Tommer full FIFO";

      for i in 0 to 15 loop
         read_fifo(std_logic_vector(to_unsigned(i, 8)));
      end loop;

      assert buffer_empty = '1'
         report "FIFO skal vaere tom!"
         severity error;

      assert buffer_full = '0'
         report "FIFO skal ikke vaere full!"
         severity error;

      assert buffer_count = 0
         report "Buffer_count skal vaere null!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 8: Tester wrap-around av head og tail
      --------------------------------------------------------------------------

      report "TEST 8: Wrap-around";

      for i in 0 to 39 loop
         write_fifo(std_logic_vector(to_unsigned(i, 8)));
         read_fifo(std_logic_vector(to_unsigned(i, 8)));
      end loop;

      assert buffer_count = 0
         report "Feil buffer_count etter wrap-around!"
         severity error;

      assert buffer_empty = '1'
         report "FIFO skal vaere tom etter wrap-around!"
         severity error;


      --------------------------------------------------------------------------
      -- TEST 9: Samtidig lesing og skriving
      --------------------------------------------------------------------------

      report "TEST 9: Samtidig lesing og skriving";

      write_fifo(x"11");
      write_fifo(x"22");

      wait until falling_edge(clk);

      rx_data <= x"33";
      rx_done <= '1';
      read_en <= '1';

      wait until rising_edge(clk);
      wait for 1 ns;

      rx_done <= '0';
      read_en <= '0';

      assert read_valid = '1'
         report "Read_valid skal vaere hoy!"
         severity error;

      assert read_data = x"11"
         report "Feil data ved samtidig lesing og skriving!"
         severity error;

      assert buffer_count = 2
         report "Buffer_count skal vaere uendret!"
         severity error;

      read_fifo(x"22");
      read_fifo(x"33");

      assert buffer_empty = '1'
         report "FIFO skal vaere tom!"
         severity error;


      --------------------------------------------------------------------------
      -- Simulering ferdig
      --------------------------------------------------------------------------

      wait for 100 ns;

      report "Simulering av FIFO er ferdig!" severity note;

      std.env.stop;
      wait;

   end process p_main;

end architecture SimulationModel;
