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

entity peripheral_mpram_ahb4_vhdl is -- Adapt the scalar packaged AHB4 ports to the core's indexed bus ports.
  port (
    -- Common and peripheral signals
    HRESETn : in    std_logic;
    HCLK    : in    std_logic;

    -- AHB4 slave interface 0
    s00_ahb4_hsel      : in    std_logic;
    s00_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s00_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s00_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s00_ahb4_hwrite    : in    std_logic;
    s00_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s00_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s00_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s00_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s00_ahb4_hmastlock : in    std_logic;
    s00_ahb4_hready    : in    std_logic;
    s00_ahb4_hreadyout : out   std_logic;
    s00_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 1
    s01_ahb4_hsel      : in    std_logic;
    s01_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s01_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s01_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s01_ahb4_hwrite    : in    std_logic;
    s01_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s01_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s01_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s01_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s01_ahb4_hmastlock : in    std_logic;
    s01_ahb4_hready    : in    std_logic;
    s01_ahb4_hreadyout : out   std_logic;
    s01_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 2
    s02_ahb4_hsel      : in    std_logic;
    s02_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s02_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s02_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s02_ahb4_hwrite    : in    std_logic;
    s02_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s02_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s02_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s02_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s02_ahb4_hmastlock : in    std_logic;
    s02_ahb4_hready    : in    std_logic;
    s02_ahb4_hreadyout : out   std_logic;
    s02_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 3
    s03_ahb4_hsel      : in    std_logic;
    s03_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s03_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s03_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s03_ahb4_hwrite    : in    std_logic;
    s03_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s03_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s03_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s03_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s03_ahb4_hmastlock : in    std_logic;
    s03_ahb4_hready    : in    std_logic;
    s03_ahb4_hreadyout : out   std_logic;
    s03_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 4
    s04_ahb4_hsel      : in    std_logic;
    s04_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s04_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s04_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s04_ahb4_hwrite    : in    std_logic;
    s04_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s04_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s04_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s04_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s04_ahb4_hmastlock : in    std_logic;
    s04_ahb4_hready    : in    std_logic;
    s04_ahb4_hreadyout : out   std_logic;
    s04_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 5
    s05_ahb4_hsel      : in    std_logic;
    s05_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s05_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s05_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s05_ahb4_hwrite    : in    std_logic;
    s05_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s05_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s05_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s05_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s05_ahb4_hmastlock : in    std_logic;
    s05_ahb4_hready    : in    std_logic;
    s05_ahb4_hreadyout : out   std_logic;
    s05_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 6
    s06_ahb4_hsel      : in    std_logic;
    s06_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s06_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s06_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s06_ahb4_hwrite    : in    std_logic;
    s06_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s06_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s06_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s06_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s06_ahb4_hmastlock : in    std_logic;
    s06_ahb4_hready    : in    std_logic;
    s06_ahb4_hreadyout : out   std_logic;
    s06_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 7
    s07_ahb4_hsel      : in    std_logic;
    s07_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s07_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s07_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s07_ahb4_hwrite    : in    std_logic;
    s07_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s07_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s07_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s07_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s07_ahb4_hmastlock : in    std_logic;
    s07_ahb4_hready    : in    std_logic;
    s07_ahb4_hreadyout : out   std_logic;
    s07_ahb4_hresp     : out   std_logic
  );
end entity peripheral_mpram_ahb4_vhdl;

architecture rtl of peripheral_mpram_ahb4_vhdl is -- Connect the packaged interfaces to the per-core RAM controller.

begin

  -- Gather the eight packaged interface instances into indexed bus connections.
  u_peripheral : entity work.peripheral_mpram_ahb4
    port map (
      hreset_n     => HRESETn,
      hclk         => HCLK,
      hsel(0)      => s00_ahb4_hsel,
      hsel(1)      => s01_ahb4_hsel,
      hsel(2)      => s02_ahb4_hsel,
      hsel(3)      => s03_ahb4_hsel,
      hsel(4)      => s04_ahb4_hsel,
      hsel(5)      => s05_ahb4_hsel,
      hsel(6)      => s06_ahb4_hsel,
      hsel(7)      => s07_ahb4_hsel,
      haddr(0)     => s00_ahb4_haddr,
      haddr(1)     => s01_ahb4_haddr,
      haddr(2)     => s02_ahb4_haddr,
      haddr(3)     => s03_ahb4_haddr,
      haddr(4)     => s04_ahb4_haddr,
      haddr(5)     => s05_ahb4_haddr,
      haddr(6)     => s06_ahb4_haddr,
      haddr(7)     => s07_ahb4_haddr,
      hwdata(0)    => s00_ahb4_hwdata,
      hwdata(1)    => s01_ahb4_hwdata,
      hwdata(2)    => s02_ahb4_hwdata,
      hwdata(3)    => s03_ahb4_hwdata,
      hwdata(4)    => s04_ahb4_hwdata,
      hwdata(5)    => s05_ahb4_hwdata,
      hwdata(6)    => s06_ahb4_hwdata,
      hwdata(7)    => s07_ahb4_hwdata,
      hrdata(0)    => s00_ahb4_hrdata,
      hrdata(1)    => s01_ahb4_hrdata,
      hrdata(2)    => s02_ahb4_hrdata,
      hrdata(3)    => s03_ahb4_hrdata,
      hrdata(4)    => s04_ahb4_hrdata,
      hrdata(5)    => s05_ahb4_hrdata,
      hrdata(6)    => s06_ahb4_hrdata,
      hrdata(7)    => s07_ahb4_hrdata,
      hwrite(0)    => s00_ahb4_hwrite,
      hwrite(1)    => s01_ahb4_hwrite,
      hwrite(2)    => s02_ahb4_hwrite,
      hwrite(3)    => s03_ahb4_hwrite,
      hwrite(4)    => s04_ahb4_hwrite,
      hwrite(5)    => s05_ahb4_hwrite,
      hwrite(6)    => s06_ahb4_hwrite,
      hwrite(7)    => s07_ahb4_hwrite,
      hsize(0)     => s00_ahb4_hsize,
      hsize(1)     => s01_ahb4_hsize,
      hsize(2)     => s02_ahb4_hsize,
      hsize(3)     => s03_ahb4_hsize,
      hsize(4)     => s04_ahb4_hsize,
      hsize(5)     => s05_ahb4_hsize,
      hsize(6)     => s06_ahb4_hsize,
      hsize(7)     => s07_ahb4_hsize,
      hburst(0)    => s00_ahb4_hburst,
      hburst(1)    => s01_ahb4_hburst,
      hburst(2)    => s02_ahb4_hburst,
      hburst(3)    => s03_ahb4_hburst,
      hburst(4)    => s04_ahb4_hburst,
      hburst(5)    => s05_ahb4_hburst,
      hburst(6)    => s06_ahb4_hburst,
      hburst(7)    => s07_ahb4_hburst,
      hprot(0)     => s00_ahb4_hprot,
      hprot(1)     => s01_ahb4_hprot,
      hprot(2)     => s02_ahb4_hprot,
      hprot(3)     => s03_ahb4_hprot,
      hprot(4)     => s04_ahb4_hprot,
      hprot(5)     => s05_ahb4_hprot,
      hprot(6)     => s06_ahb4_hprot,
      hprot(7)     => s07_ahb4_hprot,
      htrans(0)    => s00_ahb4_htrans,
      htrans(1)    => s01_ahb4_htrans,
      htrans(2)    => s02_ahb4_htrans,
      htrans(3)    => s03_ahb4_htrans,
      htrans(4)    => s04_ahb4_htrans,
      htrans(5)    => s05_ahb4_htrans,
      htrans(6)    => s06_ahb4_htrans,
      htrans(7)    => s07_ahb4_htrans,
      hmastlock(0) => s00_ahb4_hmastlock,
      hmastlock(1) => s01_ahb4_hmastlock,
      hmastlock(2) => s02_ahb4_hmastlock,
      hmastlock(3) => s03_ahb4_hmastlock,
      hmastlock(4) => s04_ahb4_hmastlock,
      hmastlock(5) => s05_ahb4_hmastlock,
      hmastlock(6) => s06_ahb4_hmastlock,
      hmastlock(7) => s07_ahb4_hmastlock,
      hready(0)    => s00_ahb4_hready,
      hready(1)    => s01_ahb4_hready,
      hready(2)    => s02_ahb4_hready,
      hready(3)    => s03_ahb4_hready,
      hready(4)    => s04_ahb4_hready,
      hready(5)    => s05_ahb4_hready,
      hready(6)    => s06_ahb4_hready,
      hready(7)    => s07_ahb4_hready,
      hreadyout(0) => s00_ahb4_hreadyout,
      hreadyout(1) => s01_ahb4_hreadyout,
      hreadyout(2) => s02_ahb4_hreadyout,
      hreadyout(3) => s03_ahb4_hreadyout,
      hreadyout(4) => s04_ahb4_hreadyout,
      hreadyout(5) => s05_ahb4_hreadyout,
      hreadyout(6) => s06_ahb4_hreadyout,
      hreadyout(7) => s07_ahb4_hreadyout,
      hresp(0)     => s00_ahb4_hresp,
      hresp(1)     => s01_ahb4_hresp,
      hresp(2)     => s02_ahb4_hresp,
      hresp(3)     => s03_ahb4_hresp,
      hresp(4)     => s04_ahb4_hresp,
      hresp(5)     => s05_ahb4_hresp,
      hresp(6)     => s06_ahb4_hresp,
      hresp(7)     => s07_ahb4_hresp
    );

end architecture rtl;
