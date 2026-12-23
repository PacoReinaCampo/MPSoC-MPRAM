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
--              Multi Port RAM                                                --
--              Wishbone Bus Interface                                        --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2018-2019 by the author(s)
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
--   Olof Kindgren <olof.kindgren@gmail.com>
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use ieee.math_real.all;
  use work.vhdl_pkg.all;
  use work.peripheral_wb_pkg.all;

-- Store one port's data behind the Wishbone bus controller.

entity peripheral_mpram_generic_wb is
  generic (
    -- Memory capacity in words.
    DEPTH : integer := 256;
    -- Reserved name for a memory initialization file.
    MEMFILE : string := "";

    -- Number of bits in a word address.
    AW : integer := integer(ceil(log2(real(DEPTH))));
    -- Number of bits in a data word.
    DW : integer := 32
  );
  port (
    -- Rising-edge clock.
    clk : in    std_logic;
    -- One enable for each of the four write byte lanes.
    we : in    std_logic_vector(3 downto 0);
    -- Payload to store on a write.
    din : in    std_logic_vector(DW - 1 downto 0);
    -- Word index for the write.
    waddr : in    std_logic_vector(AW - 1 downto 0);
    -- Word index for the read.
    raddr : in    std_logic_vector(AW - 1 downto 0);
    -- Selected memory word.
    dout : out   std_logic_vector(DW - 1 downto 0)
  );
end entity peripheral_mpram_generic_wb;

-- Implement the configured memory and its read path.

architecture rtl of peripheral_mpram_generic_wb is

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  -- Word storage indexed by the requested address.
  signal mem : std_logic_matrix_t(DEPTH - 1 downto 0)(DW - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------
  -- Apply the four byte enables and sample the addressed word on each rising edge.
  p_memory_access : process (clk)
  begin

    if (rising_edge(clk)) then
      if (we(0) = '1') then
        mem(to_integer(unsigned(waddr)))(7 downto 0) <= din(7 downto 0);
      end if;
      if (we(1) = '1') then
        mem(to_integer(unsigned(waddr)))(15 downto 8) <= din(15 downto 8);
      end if;
      if (we(2) = '1') then
        mem(to_integer(unsigned(waddr)))(23 downto 16) <= din(23 downto 16);
      end if;
      if (we(3) = '1') then
        mem(to_integer(unsigned(waddr)))(31 downto 24) <= din(31 downto 24);
      end if;
      dout <= mem(to_integer(unsigned(raddr)));
    end if;

  end process p_memory_access;

  -- Reserve the memory initialization hook for a nonempty file name.

  gen_initialization : if gen_file_requested : (MEMFILE /= "") generate
  end generate gen_initialization;

end architecture rtl;
