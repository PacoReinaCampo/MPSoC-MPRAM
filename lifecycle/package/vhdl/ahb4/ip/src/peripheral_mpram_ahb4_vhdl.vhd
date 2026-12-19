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
--              AHB4 Bus Interface                                            --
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

entity peripheral_mpram_ahb4_vhdl is
  port (
    -- Common and peripheral signals
    HRESETn                   : in  std_logic;
    HCLK                      : in  std_logic;

    -- AHB4 slave interface 0
    s00_ahb4_hsel             : in  std_logic;
    s00_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s00_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s00_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s00_ahb4_hwrite           : in  std_logic;
    s00_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s00_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s00_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s00_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s00_ahb4_hmastlock        : in  std_logic;
    s00_ahb4_hready           : in  std_logic;
    s00_ahb4_hreadyout        : out std_logic;
    s00_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 1
    s01_ahb4_hsel             : in  std_logic;
    s01_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s01_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s01_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s01_ahb4_hwrite           : in  std_logic;
    s01_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s01_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s01_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s01_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s01_ahb4_hmastlock        : in  std_logic;
    s01_ahb4_hready           : in  std_logic;
    s01_ahb4_hreadyout        : out std_logic;
    s01_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 2
    s02_ahb4_hsel             : in  std_logic;
    s02_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s02_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s02_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s02_ahb4_hwrite           : in  std_logic;
    s02_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s02_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s02_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s02_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s02_ahb4_hmastlock        : in  std_logic;
    s02_ahb4_hready           : in  std_logic;
    s02_ahb4_hreadyout        : out std_logic;
    s02_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 3
    s03_ahb4_hsel             : in  std_logic;
    s03_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s03_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s03_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s03_ahb4_hwrite           : in  std_logic;
    s03_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s03_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s03_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s03_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s03_ahb4_hmastlock        : in  std_logic;
    s03_ahb4_hready           : in  std_logic;
    s03_ahb4_hreadyout        : out std_logic;
    s03_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 4
    s04_ahb4_hsel             : in  std_logic;
    s04_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s04_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s04_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s04_ahb4_hwrite           : in  std_logic;
    s04_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s04_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s04_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s04_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s04_ahb4_hmastlock        : in  std_logic;
    s04_ahb4_hready           : in  std_logic;
    s04_ahb4_hreadyout        : out std_logic;
    s04_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 5
    s05_ahb4_hsel             : in  std_logic;
    s05_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s05_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s05_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s05_ahb4_hwrite           : in  std_logic;
    s05_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s05_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s05_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s05_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s05_ahb4_hmastlock        : in  std_logic;
    s05_ahb4_hready           : in  std_logic;
    s05_ahb4_hreadyout        : out std_logic;
    s05_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 6
    s06_ahb4_hsel             : in  std_logic;
    s06_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s06_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s06_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s06_ahb4_hwrite           : in  std_logic;
    s06_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s06_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s06_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s06_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s06_ahb4_hmastlock        : in  std_logic;
    s06_ahb4_hready           : in  std_logic;
    s06_ahb4_hreadyout        : out std_logic;
    s06_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 7
    s07_ahb4_hsel             : in  std_logic;
    s07_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s07_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s07_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s07_ahb4_hwrite           : in  std_logic;
    s07_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s07_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s07_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s07_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s07_ahb4_hmastlock        : in  std_logic;
    s07_ahb4_hready           : in  std_logic;
    s07_ahb4_hreadyout        : out std_logic;
    s07_ahb4_hresp            : out std_logic
  );
end entity peripheral_mpram_ahb4_vhdl;

architecture rtl of peripheral_mpram_ahb4_vhdl is
begin

  u_peripheral : entity work.peripheral_mpram_ahb4
    port map (
      HRESETn                   => HRESETn,
      HCLK                      => HCLK,
      HSEL(0)                   => s00_ahb4_hsel,
      HSEL(1)                   => s01_ahb4_hsel,
      HSEL(2)                   => s02_ahb4_hsel,
      HSEL(3)                   => s03_ahb4_hsel,
      HSEL(4)                   => s04_ahb4_hsel,
      HSEL(5)                   => s05_ahb4_hsel,
      HSEL(6)                   => s06_ahb4_hsel,
      HSEL(7)                   => s07_ahb4_hsel,
      HADDR(0)                  => s00_ahb4_haddr,
      HADDR(1)                  => s01_ahb4_haddr,
      HADDR(2)                  => s02_ahb4_haddr,
      HADDR(3)                  => s03_ahb4_haddr,
      HADDR(4)                  => s04_ahb4_haddr,
      HADDR(5)                  => s05_ahb4_haddr,
      HADDR(6)                  => s06_ahb4_haddr,
      HADDR(7)                  => s07_ahb4_haddr,
      HWDATA(0)                 => s00_ahb4_hwdata,
      HWDATA(1)                 => s01_ahb4_hwdata,
      HWDATA(2)                 => s02_ahb4_hwdata,
      HWDATA(3)                 => s03_ahb4_hwdata,
      HWDATA(4)                 => s04_ahb4_hwdata,
      HWDATA(5)                 => s05_ahb4_hwdata,
      HWDATA(6)                 => s06_ahb4_hwdata,
      HWDATA(7)                 => s07_ahb4_hwdata,
      HRDATA(0)                 => s00_ahb4_hrdata,
      HRDATA(1)                 => s01_ahb4_hrdata,
      HRDATA(2)                 => s02_ahb4_hrdata,
      HRDATA(3)                 => s03_ahb4_hrdata,
      HRDATA(4)                 => s04_ahb4_hrdata,
      HRDATA(5)                 => s05_ahb4_hrdata,
      HRDATA(6)                 => s06_ahb4_hrdata,
      HRDATA(7)                 => s07_ahb4_hrdata,
      HWRITE(0)                 => s00_ahb4_hwrite,
      HWRITE(1)                 => s01_ahb4_hwrite,
      HWRITE(2)                 => s02_ahb4_hwrite,
      HWRITE(3)                 => s03_ahb4_hwrite,
      HWRITE(4)                 => s04_ahb4_hwrite,
      HWRITE(5)                 => s05_ahb4_hwrite,
      HWRITE(6)                 => s06_ahb4_hwrite,
      HWRITE(7)                 => s07_ahb4_hwrite,
      HSIZE(0)                  => s00_ahb4_hsize,
      HSIZE(1)                  => s01_ahb4_hsize,
      HSIZE(2)                  => s02_ahb4_hsize,
      HSIZE(3)                  => s03_ahb4_hsize,
      HSIZE(4)                  => s04_ahb4_hsize,
      HSIZE(5)                  => s05_ahb4_hsize,
      HSIZE(6)                  => s06_ahb4_hsize,
      HSIZE(7)                  => s07_ahb4_hsize,
      HBURST(0)                 => s00_ahb4_hburst,
      HBURST(1)                 => s01_ahb4_hburst,
      HBURST(2)                 => s02_ahb4_hburst,
      HBURST(3)                 => s03_ahb4_hburst,
      HBURST(4)                 => s04_ahb4_hburst,
      HBURST(5)                 => s05_ahb4_hburst,
      HBURST(6)                 => s06_ahb4_hburst,
      HBURST(7)                 => s07_ahb4_hburst,
      HPROT(0)                  => s00_ahb4_hprot,
      HPROT(1)                  => s01_ahb4_hprot,
      HPROT(2)                  => s02_ahb4_hprot,
      HPROT(3)                  => s03_ahb4_hprot,
      HPROT(4)                  => s04_ahb4_hprot,
      HPROT(5)                  => s05_ahb4_hprot,
      HPROT(6)                  => s06_ahb4_hprot,
      HPROT(7)                  => s07_ahb4_hprot,
      HTRANS(0)                 => s00_ahb4_htrans,
      HTRANS(1)                 => s01_ahb4_htrans,
      HTRANS(2)                 => s02_ahb4_htrans,
      HTRANS(3)                 => s03_ahb4_htrans,
      HTRANS(4)                 => s04_ahb4_htrans,
      HTRANS(5)                 => s05_ahb4_htrans,
      HTRANS(6)                 => s06_ahb4_htrans,
      HTRANS(7)                 => s07_ahb4_htrans,
      HMASTLOCK(0)              => s00_ahb4_hmastlock,
      HMASTLOCK(1)              => s01_ahb4_hmastlock,
      HMASTLOCK(2)              => s02_ahb4_hmastlock,
      HMASTLOCK(3)              => s03_ahb4_hmastlock,
      HMASTLOCK(4)              => s04_ahb4_hmastlock,
      HMASTLOCK(5)              => s05_ahb4_hmastlock,
      HMASTLOCK(6)              => s06_ahb4_hmastlock,
      HMASTLOCK(7)              => s07_ahb4_hmastlock,
      HREADY(0)                 => s00_ahb4_hready,
      HREADY(1)                 => s01_ahb4_hready,
      HREADY(2)                 => s02_ahb4_hready,
      HREADY(3)                 => s03_ahb4_hready,
      HREADY(4)                 => s04_ahb4_hready,
      HREADY(5)                 => s05_ahb4_hready,
      HREADY(6)                 => s06_ahb4_hready,
      HREADY(7)                 => s07_ahb4_hready,
      HREADYOUT(0)              => s00_ahb4_hreadyout,
      HREADYOUT(1)              => s01_ahb4_hreadyout,
      HREADYOUT(2)              => s02_ahb4_hreadyout,
      HREADYOUT(3)              => s03_ahb4_hreadyout,
      HREADYOUT(4)              => s04_ahb4_hreadyout,
      HREADYOUT(5)              => s05_ahb4_hreadyout,
      HREADYOUT(6)              => s06_ahb4_hreadyout,
      HREADYOUT(7)              => s07_ahb4_hreadyout,
      HRESP(0)                  => s00_ahb4_hresp,
      HRESP(1)                  => s01_ahb4_hresp,
      HRESP(2)                  => s02_ahb4_hresp,
      HRESP(3)                  => s03_ahb4_hresp,
      HRESP(4)                  => s04_ahb4_hresp,
      HRESP(5)                  => s05_ahb4_hresp,
      HRESP(6)                  => s06_ahb4_hresp,
      HRESP(7)                  => s07_ahb4_hresp
    );

end architecture rtl;
