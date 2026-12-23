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

entity peripheral_mpram_apb4_vhdl is -- Adapt the scalar packaged APB4 ports to the core's indexed bus ports.
  port (
    -- Common and peripheral signals
    PRESETn : in    std_logic;
    PCLK    : in    std_logic;

    -- APB4 slave interface 0
    s00_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s00_apb4_psel    : in    std_logic;
    s00_apb4_penable : in    std_logic;
    s00_apb4_pwrite  : in    std_logic;
    s00_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s00_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s00_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s00_apb4_pready  : out   std_logic;
    s00_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 1
    s01_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s01_apb4_psel    : in    std_logic;
    s01_apb4_penable : in    std_logic;
    s01_apb4_pwrite  : in    std_logic;
    s01_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s01_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s01_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s01_apb4_pready  : out   std_logic;
    s01_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 2
    s02_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s02_apb4_psel    : in    std_logic;
    s02_apb4_penable : in    std_logic;
    s02_apb4_pwrite  : in    std_logic;
    s02_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s02_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s02_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s02_apb4_pready  : out   std_logic;
    s02_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 3
    s03_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s03_apb4_psel    : in    std_logic;
    s03_apb4_penable : in    std_logic;
    s03_apb4_pwrite  : in    std_logic;
    s03_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s03_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s03_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s03_apb4_pready  : out   std_logic;
    s03_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 4
    s04_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s04_apb4_psel    : in    std_logic;
    s04_apb4_penable : in    std_logic;
    s04_apb4_pwrite  : in    std_logic;
    s04_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s04_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s04_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s04_apb4_pready  : out   std_logic;
    s04_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 5
    s05_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s05_apb4_psel    : in    std_logic;
    s05_apb4_penable : in    std_logic;
    s05_apb4_pwrite  : in    std_logic;
    s05_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s05_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s05_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s05_apb4_pready  : out   std_logic;
    s05_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 6
    s06_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s06_apb4_psel    : in    std_logic;
    s06_apb4_penable : in    std_logic;
    s06_apb4_pwrite  : in    std_logic;
    s06_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s06_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s06_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s06_apb4_pready  : out   std_logic;
    s06_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 7
    s07_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s07_apb4_psel    : in    std_logic;
    s07_apb4_penable : in    std_logic;
    s07_apb4_pwrite  : in    std_logic;
    s07_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s07_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s07_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s07_apb4_pready  : out   std_logic;
    s07_apb4_pslverr : out   std_logic
  );
end entity peripheral_mpram_apb4_vhdl;

architecture rtl of peripheral_mpram_apb4_vhdl is -- Connect the packaged interfaces to the per-core RAM controller.

begin

  -- Gather the eight packaged interface instances into indexed bus connections.
  u_peripheral : entity work.peripheral_mpram_apb4
    port map (
      paddr(0)   => s00_apb4_paddr,
      paddr(1)   => s01_apb4_paddr,
      paddr(2)   => s02_apb4_paddr,
      paddr(3)   => s03_apb4_paddr,
      paddr(4)   => s04_apb4_paddr,
      paddr(5)   => s05_apb4_paddr,
      paddr(6)   => s06_apb4_paddr,
      paddr(7)   => s07_apb4_paddr,
      preset_n   => PRESETn,
      pclk       => PCLK,
      psel(0)    => s00_apb4_psel,
      psel(1)    => s01_apb4_psel,
      psel(2)    => s02_apb4_psel,
      psel(3)    => s03_apb4_psel,
      psel(4)    => s04_apb4_psel,
      psel(5)    => s05_apb4_psel,
      psel(6)    => s06_apb4_psel,
      psel(7)    => s07_apb4_psel,
      penable(0) => s00_apb4_penable,
      penable(1) => s01_apb4_penable,
      penable(2) => s02_apb4_penable,
      penable(3) => s03_apb4_penable,
      penable(4) => s04_apb4_penable,
      penable(5) => s05_apb4_penable,
      penable(6) => s06_apb4_penable,
      penable(7) => s07_apb4_penable,
      pwrite(0)  => s00_apb4_pwrite,
      pwrite(1)  => s01_apb4_pwrite,
      pwrite(2)  => s02_apb4_pwrite,
      pwrite(3)  => s03_apb4_pwrite,
      pwrite(4)  => s04_apb4_pwrite,
      pwrite(5)  => s05_apb4_pwrite,
      pwrite(6)  => s06_apb4_pwrite,
      pwrite(7)  => s07_apb4_pwrite,
      pwdata(0)  => s00_apb4_pwdata,
      pwdata(1)  => s01_apb4_pwdata,
      pwdata(2)  => s02_apb4_pwdata,
      pwdata(3)  => s03_apb4_pwdata,
      pwdata(4)  => s04_apb4_pwdata,
      pwdata(5)  => s05_apb4_pwdata,
      pwdata(6)  => s06_apb4_pwdata,
      pwdata(7)  => s07_apb4_pwdata,
      pstrb(0)   => s00_apb4_pstrb,
      pstrb(1)   => s01_apb4_pstrb,
      pstrb(2)   => s02_apb4_pstrb,
      pstrb(3)   => s03_apb4_pstrb,
      pstrb(4)   => s04_apb4_pstrb,
      pstrb(5)   => s05_apb4_pstrb,
      pstrb(6)   => s06_apb4_pstrb,
      pstrb(7)   => s07_apb4_pstrb,
      prdata(0)  => s00_apb4_prdata,
      prdata(1)  => s01_apb4_prdata,
      prdata(2)  => s02_apb4_prdata,
      prdata(3)  => s03_apb4_prdata,
      prdata(4)  => s04_apb4_prdata,
      prdata(5)  => s05_apb4_prdata,
      prdata(6)  => s06_apb4_prdata,
      prdata(7)  => s07_apb4_prdata,
      pready(0)  => s00_apb4_pready,
      pready(1)  => s01_apb4_pready,
      pready(2)  => s02_apb4_pready,
      pready(3)  => s03_apb4_pready,
      pready(4)  => s04_apb4_pready,
      pready(5)  => s05_apb4_pready,
      pready(6)  => s06_apb4_pready,
      pready(7)  => s07_apb4_pready,
      pslverr(0) => s00_apb4_pslverr,
      pslverr(1) => s01_apb4_pslverr,
      pslverr(2) => s02_apb4_pslverr,
      pslverr(3) => s03_apb4_pslverr,
      pslverr(4) => s04_apb4_pslverr,
      pslverr(5) => s05_apb4_pslverr,
      pslverr(6) => s06_apb4_pslverr,
      pslverr(7) => s07_apb4_pslverr
    );

end architecture rtl;
