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
--              APB4 Bus Interface                                            --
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

entity peripheral_mpram_apb4_vhdl is
  port (
    -- Common and peripheral signals
    PRESETn                   : in  std_logic;
    PCLK                      : in  std_logic;

    -- APB4 slave interface 0
    s00_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s00_apb4_psel             : in  std_logic;
    s00_apb4_penable          : in  std_logic;
    s00_apb4_pwrite           : in  std_logic;
    s00_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s00_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s00_apb4_prdata           : out std_logic_vector(31 downto 0);
    s00_apb4_pready           : out std_logic;
    s00_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 1
    s01_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s01_apb4_psel             : in  std_logic;
    s01_apb4_penable          : in  std_logic;
    s01_apb4_pwrite           : in  std_logic;
    s01_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s01_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s01_apb4_prdata           : out std_logic_vector(31 downto 0);
    s01_apb4_pready           : out std_logic;
    s01_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 2
    s02_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s02_apb4_psel             : in  std_logic;
    s02_apb4_penable          : in  std_logic;
    s02_apb4_pwrite           : in  std_logic;
    s02_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s02_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s02_apb4_prdata           : out std_logic_vector(31 downto 0);
    s02_apb4_pready           : out std_logic;
    s02_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 3
    s03_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s03_apb4_psel             : in  std_logic;
    s03_apb4_penable          : in  std_logic;
    s03_apb4_pwrite           : in  std_logic;
    s03_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s03_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s03_apb4_prdata           : out std_logic_vector(31 downto 0);
    s03_apb4_pready           : out std_logic;
    s03_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 4
    s04_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s04_apb4_psel             : in  std_logic;
    s04_apb4_penable          : in  std_logic;
    s04_apb4_pwrite           : in  std_logic;
    s04_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s04_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s04_apb4_prdata           : out std_logic_vector(31 downto 0);
    s04_apb4_pready           : out std_logic;
    s04_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 5
    s05_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s05_apb4_psel             : in  std_logic;
    s05_apb4_penable          : in  std_logic;
    s05_apb4_pwrite           : in  std_logic;
    s05_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s05_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s05_apb4_prdata           : out std_logic_vector(31 downto 0);
    s05_apb4_pready           : out std_logic;
    s05_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 6
    s06_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s06_apb4_psel             : in  std_logic;
    s06_apb4_penable          : in  std_logic;
    s06_apb4_pwrite           : in  std_logic;
    s06_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s06_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s06_apb4_prdata           : out std_logic_vector(31 downto 0);
    s06_apb4_pready           : out std_logic;
    s06_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 7
    s07_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s07_apb4_psel             : in  std_logic;
    s07_apb4_penable          : in  std_logic;
    s07_apb4_pwrite           : in  std_logic;
    s07_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s07_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s07_apb4_prdata           : out std_logic_vector(31 downto 0);
    s07_apb4_pready           : out std_logic;
    s07_apb4_pslverr          : out std_logic
  );
end entity peripheral_mpram_apb4_vhdl;

architecture rtl of peripheral_mpram_apb4_vhdl is
begin

  u_peripheral : entity work.peripheral_mpram_apb4
    port map (
      PADDR(0)                  => s00_apb4_paddr,
      PADDR(1)                  => s01_apb4_paddr,
      PADDR(2)                  => s02_apb4_paddr,
      PADDR(3)                  => s03_apb4_paddr,
      PADDR(4)                  => s04_apb4_paddr,
      PADDR(5)                  => s05_apb4_paddr,
      PADDR(6)                  => s06_apb4_paddr,
      PADDR(7)                  => s07_apb4_paddr,
      PRESETn                   => PRESETn,
      PCLK                      => PCLK,
      PSEL(0)                   => s00_apb4_psel,
      PSEL(1)                   => s01_apb4_psel,
      PSEL(2)                   => s02_apb4_psel,
      PSEL(3)                   => s03_apb4_psel,
      PSEL(4)                   => s04_apb4_psel,
      PSEL(5)                   => s05_apb4_psel,
      PSEL(6)                   => s06_apb4_psel,
      PSEL(7)                   => s07_apb4_psel,
      PENABLE(0)                => s00_apb4_penable,
      PENABLE(1)                => s01_apb4_penable,
      PENABLE(2)                => s02_apb4_penable,
      PENABLE(3)                => s03_apb4_penable,
      PENABLE(4)                => s04_apb4_penable,
      PENABLE(5)                => s05_apb4_penable,
      PENABLE(6)                => s06_apb4_penable,
      PENABLE(7)                => s07_apb4_penable,
      PWRITE(0)                 => s00_apb4_pwrite,
      PWRITE(1)                 => s01_apb4_pwrite,
      PWRITE(2)                 => s02_apb4_pwrite,
      PWRITE(3)                 => s03_apb4_pwrite,
      PWRITE(4)                 => s04_apb4_pwrite,
      PWRITE(5)                 => s05_apb4_pwrite,
      PWRITE(6)                 => s06_apb4_pwrite,
      PWRITE(7)                 => s07_apb4_pwrite,
      PWDATA(0)                 => s00_apb4_pwdata,
      PWDATA(1)                 => s01_apb4_pwdata,
      PWDATA(2)                 => s02_apb4_pwdata,
      PWDATA(3)                 => s03_apb4_pwdata,
      PWDATA(4)                 => s04_apb4_pwdata,
      PWDATA(5)                 => s05_apb4_pwdata,
      PWDATA(6)                 => s06_apb4_pwdata,
      PWDATA(7)                 => s07_apb4_pwdata,
      PSTRB(0)                  => s00_apb4_pstrb,
      PSTRB(1)                  => s01_apb4_pstrb,
      PSTRB(2)                  => s02_apb4_pstrb,
      PSTRB(3)                  => s03_apb4_pstrb,
      PSTRB(4)                  => s04_apb4_pstrb,
      PSTRB(5)                  => s05_apb4_pstrb,
      PSTRB(6)                  => s06_apb4_pstrb,
      PSTRB(7)                  => s07_apb4_pstrb,
      PRDATA(0)                 => s00_apb4_prdata,
      PRDATA(1)                 => s01_apb4_prdata,
      PRDATA(2)                 => s02_apb4_prdata,
      PRDATA(3)                 => s03_apb4_prdata,
      PRDATA(4)                 => s04_apb4_prdata,
      PRDATA(5)                 => s05_apb4_prdata,
      PRDATA(6)                 => s06_apb4_prdata,
      PRDATA(7)                 => s07_apb4_prdata,
      PREADY(0)                 => s00_apb4_pready,
      PREADY(1)                 => s01_apb4_pready,
      PREADY(2)                 => s02_apb4_pready,
      PREADY(3)                 => s03_apb4_pready,
      PREADY(4)                 => s04_apb4_pready,
      PREADY(5)                 => s05_apb4_pready,
      PREADY(6)                 => s06_apb4_pready,
      PREADY(7)                 => s07_apb4_pready,
      PSLVERR(0)                => s00_apb4_pslverr,
      PSLVERR(1)                => s01_apb4_pslverr,
      PSLVERR(2)                => s02_apb4_pslverr,
      PSLVERR(3)                => s03_apb4_pslverr,
      PSLVERR(4)                => s04_apb4_pslverr,
      PSLVERR(5)                => s05_apb4_pslverr,
      PSLVERR(6)                => s06_apb4_pslverr,
      PSLVERR(7)                => s07_apb4_pslverr
    );

end architecture rtl;
