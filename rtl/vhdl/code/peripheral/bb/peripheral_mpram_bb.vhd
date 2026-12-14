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
--              MSP430 CPU                                                    --
--              Multi Port RAM                                                --
--              BackBone Bus Interface                                        --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2015-2016 by the author(s)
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
--   Olivier Girard <olgirard@gmail.com>
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.vhdl_pkg.all;

entity peripheral_mpram_bb is
  generic (
    AW             : integer := 6;      -- Address bus
    DW             : integer := 16;     -- Data bus
    MEM_SIZE       : integer := 256;    -- Memory size in bytes
    CORES_PER_TILE : integer := 8
    );
  port (
    ram_clk : in std_logic;             -- RAM clock

    ram_addr : in  std_logic_matrix(CORES_PER_TILE-1 downto 0)(AW-1 downto 0);  -- RAM address
    ram_dout : out std_logic_matrix(CORES_PER_TILE-1 downto 0)(DW-1 downto 0);  -- RAM data output
    ram_din  : in  std_logic_matrix(CORES_PER_TILE-1 downto 0)(DW-1 downto 0);  -- RAM data input
    ram_cen  : in  std_logic_vector(CORES_PER_TILE-1 downto 0);                 -- RAM chip enable (low active)
    ram_wen  : in  std_logic_matrix(CORES_PER_TILE-1 downto 0)(1 downto 0)      -- RAM write enable (low active)
    );
end peripheral_mpram_bb;

architecture rtl of peripheral_mpram_bb is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_mpram_generic_bb
    generic (
      AW       : integer := 6;
      DW       : integer := 16;
      MEM_SIZE : integer := 256
      );
    port (
      clk   : in  std_logic;
      we    : in  std_logic_vector(1 downto 0);
      din   : in  std_logic_vector(DW-1 downto 0);
      waddr : in  std_logic_vector(AW-1 downto 0);
      raddr : in  std_logic_vector(AW-1 downto 0);
      dout  : out std_logic_vector(DW-1 downto 0)
      );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  signal ram_addr_reg : std_logic_matrix(CORES_PER_TILE-1 downto 0)(AW-1 downto 0) := (others => (others => '0'));
  signal ram_en       : std_logic_vector(CORES_PER_TILE-1 downto 0);
  signal ram_we       : std_logic_matrix(CORES_PER_TILE-1 downto 0)(1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------
  generating_0 : for t in 0 to CORES_PER_TILE - 1 generate
    ram_en(t) <= (not ram_cen(t)) and to_stdlogic(to_integer(unsigned(ram_addr(t))) < (MEM_SIZE/2));
    ram_we(t) <= (ram_en(t) and not ram_wen(t)(1)) & (ram_en(t) and not ram_wen(t)(0));

    processing_0 : process (ram_clk)
    begin
      if (rising_edge(ram_clk)) then
        if (ram_en(t) = '1') then
          ram_addr_reg(t) <= ram_addr(t);
        end if;
      end if;
    end process;

    mpram_generic_bb : peripheral_mpram_generic_bb
      generic map (
        AW       => AW,
        DW       => DW,
        MEM_SIZE => MEM_SIZE
        )
      port map (
        clk   => ram_clk,
        we    => ram_we(t),
        din   => ram_din(t),
        waddr => ram_addr(t),
        raddr => ram_addr_reg(t),
        dout  => ram_dout(t)
        );
  end generate generating_0;
end rtl;
