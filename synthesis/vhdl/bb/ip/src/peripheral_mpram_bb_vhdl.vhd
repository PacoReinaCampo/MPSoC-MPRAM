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
--              MPSoC-MPRAM CPU                                               --
--              Multi Port SRAM                                               --
--              BB Bus Interface                                              --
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
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
use ieee.std_logic_1164.all;

entity peripheral_mpram_bb_vhdl is
  port (
    -- Common and peripheral signals
    mclk                      : in  std_logic;
    puc_rst                   : in  std_logic;

    -- BB slave interface 0
    s00_bb_dout               : out std_logic_vector(15 downto 0);
    s00_bb_addr               : in  std_logic_vector(13 downto 0);
    s00_bb_din                : in  std_logic_vector(15 downto 0);
    s00_bb_en                 : in  std_logic;
    s00_bb_we                 : in  std_logic_vector(1 downto 0);

    -- BB slave interface 1
    s01_bb_dout               : out std_logic_vector(15 downto 0);
    s01_bb_addr               : in  std_logic_vector(13 downto 0);
    s01_bb_din                : in  std_logic_vector(15 downto 0);
    s01_bb_en                 : in  std_logic;
    s01_bb_we                 : in  std_logic_vector(1 downto 0);

    -- BB slave interface 2
    s02_bb_dout               : out std_logic_vector(15 downto 0);
    s02_bb_addr               : in  std_logic_vector(13 downto 0);
    s02_bb_din                : in  std_logic_vector(15 downto 0);
    s02_bb_en                 : in  std_logic;
    s02_bb_we                 : in  std_logic_vector(1 downto 0);

    -- BB slave interface 3
    s03_bb_dout               : out std_logic_vector(15 downto 0);
    s03_bb_addr               : in  std_logic_vector(13 downto 0);
    s03_bb_din                : in  std_logic_vector(15 downto 0);
    s03_bb_en                 : in  std_logic;
    s03_bb_we                 : in  std_logic_vector(1 downto 0);

    -- BB slave interface 4
    s04_bb_dout               : out std_logic_vector(15 downto 0);
    s04_bb_addr               : in  std_logic_vector(13 downto 0);
    s04_bb_din                : in  std_logic_vector(15 downto 0);
    s04_bb_en                 : in  std_logic;
    s04_bb_we                 : in  std_logic_vector(1 downto 0);

    -- BB slave interface 5
    s05_bb_dout               : out std_logic_vector(15 downto 0);
    s05_bb_addr               : in  std_logic_vector(13 downto 0);
    s05_bb_din                : in  std_logic_vector(15 downto 0);
    s05_bb_en                 : in  std_logic;
    s05_bb_we                 : in  std_logic_vector(1 downto 0);

    -- BB slave interface 6
    s06_bb_dout               : out std_logic_vector(15 downto 0);
    s06_bb_addr               : in  std_logic_vector(13 downto 0);
    s06_bb_din                : in  std_logic_vector(15 downto 0);
    s06_bb_en                 : in  std_logic;
    s06_bb_we                 : in  std_logic_vector(1 downto 0);

    -- BB slave interface 7
    s07_bb_dout               : out std_logic_vector(15 downto 0);
    s07_bb_addr               : in  std_logic_vector(13 downto 0);
    s07_bb_din                : in  std_logic_vector(15 downto 0);
    s07_bb_en                 : in  std_logic;
    s07_bb_we                 : in  std_logic_vector(1 downto 0)
  );
end entity peripheral_mpram_bb_vhdl;

architecture rtl of peripheral_mpram_bb_vhdl is
begin

  u_peripheral : entity work.peripheral_mpram_bb
    port map (
      per_dout(0)               => s00_bb_dout,
      per_dout(1)               => s01_bb_dout,
      per_dout(2)               => s02_bb_dout,
      per_dout(3)               => s03_bb_dout,
      per_dout(4)               => s04_bb_dout,
      per_dout(5)               => s05_bb_dout,
      per_dout(6)               => s06_bb_dout,
      per_dout(7)               => s07_bb_dout,
      mclk                      => mclk,
      per_addr(0)               => s00_bb_addr,
      per_addr(1)               => s01_bb_addr,
      per_addr(2)               => s02_bb_addr,
      per_addr(3)               => s03_bb_addr,
      per_addr(4)               => s04_bb_addr,
      per_addr(5)               => s05_bb_addr,
      per_addr(6)               => s06_bb_addr,
      per_addr(7)               => s07_bb_addr,
      per_din(0)                => s00_bb_din,
      per_din(1)                => s01_bb_din,
      per_din(2)                => s02_bb_din,
      per_din(3)                => s03_bb_din,
      per_din(4)                => s04_bb_din,
      per_din(5)                => s05_bb_din,
      per_din(6)                => s06_bb_din,
      per_din(7)                => s07_bb_din,
      per_en(0)                 => s00_bb_en,
      per_en(1)                 => s01_bb_en,
      per_en(2)                 => s02_bb_en,
      per_en(3)                 => s03_bb_en,
      per_en(4)                 => s04_bb_en,
      per_en(5)                 => s05_bb_en,
      per_en(6)                 => s06_bb_en,
      per_en(7)                 => s07_bb_en,
      per_we(0)                 => s00_bb_we,
      per_we(1)                 => s01_bb_we,
      per_we(2)                 => s02_bb_we,
      per_we(3)                 => s03_bb_we,
      per_we(4)                 => s04_bb_we,
      per_we(5)                 => s05_bb_we,
      per_we(6)                 => s06_bb_we,
      per_we(7)                 => s07_bb_we,
      puc_rst                   => puc_rst
    );

end architecture rtl;
