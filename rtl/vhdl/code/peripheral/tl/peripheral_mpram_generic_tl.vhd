--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              MPSoC-RISCV CPU                                               --
--              Bus Interface Unit                                            --
--              TILELINK Bus Interface                                        --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2017-2018 by the author(s)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
--
--------------------------------------------------------------------------------
-- Author(s):
--   Francisco Javier Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Store one port's data behind the TileLink bus controller.

entity peripheral_mpram_generic_tl is
  generic (
    -- Number of bits in a word address.
    PLEN : integer := 10;
    -- Number of bits in a data word.
    XLEN : integer := 64
  );
  port (
    -- Active-low asynchronous reset for the read register.
    rst : in    std_logic;
    -- Rising-edge clock.
    clk : in    std_logic;

    -- Qualifies requested memory transfers.
    req_i : in    std_logic;
    -- Selects writes when high.
    we_i : in    std_logic;
    -- One write enable per byte lane, ordered from least significant to most significant.
    be_i : in    std_logic_vector((XLEN + 7) / 8 - 1 downto 0);
    -- Word index for the addressed memory transfer.
    addr_i : in    std_logic_vector(PLEN - 1 downto 0);
    -- Payload to store on a write.
    data_i : in    std_logic_vector(XLEN - 1 downto 0);
    -- Registered output word.
    data_o : out   std_logic_vector(XLEN - 1 downto 0)
  );
end entity peripheral_mpram_generic_tl;

-- Implement the configured memory and its read path.

architecture rtl of peripheral_mpram_generic_tl is

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------
  -- One data word for each addressable location.

  type memory_array_t is array (2 ** PLEN - 1 downto 0) of std_logic_vector(XLEN - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  -- Memory Array
  -- Word storage indexed by the requested address.
  signal memory_array : memory_array_t;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- write side
  -- Write enabled byte lanes on a requested write. The final lane may be partial.
  p_memory_write : process (clk)
  begin

    if (rising_edge(clk)) then
      if (req_i = '1' and we_i = '1') then

        for byte_index in 0 to (XLEN + 7) / 8 - 1 loop

          if (be_i(byte_index) = '1') then
            if (byte_index * 8 + 8 > XLEN) then
              memory_array(to_integer(unsigned(addr_i)))(XLEN - 1 downto byte_index * 8) <= data_i(XLEN - 1 downto byte_index * 8);
            else
              memory_array(to_integer(unsigned(addr_i)))(byte_index * 8 + 7 downto byte_index * 8) <= data_i(byte_index * 8 + 7 downto byte_index * 8);
            end if;
          end if;

        end loop;

      end if;
    end if;

  end process p_memory_write;

  -- read side

  -- per Altera's recommendations. Prevents bypass logic
  -- Clear the read register on reset and sample the addressed word on each rising edge outside reset.
  p_memory_read : process (clk, rst)
  begin

    if (rst = '0') then
      data_o <= (others => '0');
    elsif (rising_edge(clk)) then
      data_o <= memory_array(to_integer(unsigned(addr_i)));
    end if;

  end process p_memory_read;

end architecture rtl;
