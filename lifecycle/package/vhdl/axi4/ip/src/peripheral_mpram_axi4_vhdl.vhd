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
--              AMBA4 AXI4 Bus Interface                                      --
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
  use ieee.numeric_std.all;
  use ieee.math_real.all;

entity peripheral_mpram_axi4_vhdl is -- Adapt the scalar packaged AXI4 ports to the core's indexed bus ports.
  port (
    -- Global Signals
    aclk    : in    std_logic;
    aresetn : in    std_logic;

    -- AXI4 Slave Interface 0
    s00_axi_awid     : in    std_logic_vector(9 downto 0);
    s00_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s00_axi_awlen    : in    std_logic_vector(7 downto 0);
    s00_axi_awsize   : in    std_logic_vector(2 downto 0);
    s00_axi_awburst  : in    std_logic_vector(1 downto 0);
    s00_axi_awlock   : in    std_logic;
    s00_axi_awcache  : in    std_logic_vector(3 downto 0);
    s00_axi_awprot   : in    std_logic_vector(2 downto 0);
    s00_axi_awqos    : in    std_logic_vector(3 downto 0);
    s00_axi_awregion : in    std_logic_vector(3 downto 0);
    s00_axi_awuser   : in    std_logic_vector(9 downto 0);
    s00_axi_awvalid  : in    std_logic;
    s00_axi_awready  : out   std_logic;
    s00_axi_wdata    : in    std_logic_vector(63 downto 0);
    s00_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s00_axi_wlast    : in    std_logic;
    s00_axi_wuser    : in    std_logic_vector(9 downto 0);
    s00_axi_wvalid   : in    std_logic;
    s00_axi_wready   : out   std_logic;
    s00_axi_bid      : out   std_logic_vector(9 downto 0);
    s00_axi_bresp    : out   std_logic_vector(1 downto 0);
    s00_axi_buser    : out   std_logic_vector(9 downto 0);
    s00_axi_bvalid   : out   std_logic;
    s00_axi_bready   : in    std_logic;
    s00_axi_arid     : in    std_logic_vector(9 downto 0);
    s00_axi_araddr   : in    std_logic_vector(12 downto 0);
    s00_axi_arlen    : in    std_logic_vector(7 downto 0);
    s00_axi_arsize   : in    std_logic_vector(2 downto 0);
    s00_axi_arburst  : in    std_logic_vector(1 downto 0);
    s00_axi_arlock   : in    std_logic;
    s00_axi_arcache  : in    std_logic_vector(3 downto 0);
    s00_axi_arprot   : in    std_logic_vector(2 downto 0);
    s00_axi_arqos    : in    std_logic_vector(3 downto 0);
    s00_axi_arregion : in    std_logic_vector(3 downto 0);
    s00_axi_aruser   : in    std_logic_vector(9 downto 0);
    s00_axi_arvalid  : in    std_logic;
    s00_axi_arready  : out   std_logic;
    s00_axi_rid      : out   std_logic_vector(9 downto 0);
    s00_axi_rdata    : out   std_logic_vector(63 downto 0);
    s00_axi_rresp    : out   std_logic_vector(1 downto 0);
    s00_axi_rlast    : out   std_logic;
    s00_axi_ruser    : out   std_logic_vector(9 downto 0);
    s00_axi_rvalid   : out   std_logic;
    s00_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 1
    s01_axi_awid     : in    std_logic_vector(9 downto 0);
    s01_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s01_axi_awlen    : in    std_logic_vector(7 downto 0);
    s01_axi_awsize   : in    std_logic_vector(2 downto 0);
    s01_axi_awburst  : in    std_logic_vector(1 downto 0);
    s01_axi_awlock   : in    std_logic;
    s01_axi_awcache  : in    std_logic_vector(3 downto 0);
    s01_axi_awprot   : in    std_logic_vector(2 downto 0);
    s01_axi_awqos    : in    std_logic_vector(3 downto 0);
    s01_axi_awregion : in    std_logic_vector(3 downto 0);
    s01_axi_awuser   : in    std_logic_vector(9 downto 0);
    s01_axi_awvalid  : in    std_logic;
    s01_axi_awready  : out   std_logic;
    s01_axi_wdata    : in    std_logic_vector(63 downto 0);
    s01_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s01_axi_wlast    : in    std_logic;
    s01_axi_wuser    : in    std_logic_vector(9 downto 0);
    s01_axi_wvalid   : in    std_logic;
    s01_axi_wready   : out   std_logic;
    s01_axi_bid      : out   std_logic_vector(9 downto 0);
    s01_axi_bresp    : out   std_logic_vector(1 downto 0);
    s01_axi_buser    : out   std_logic_vector(9 downto 0);
    s01_axi_bvalid   : out   std_logic;
    s01_axi_bready   : in    std_logic;
    s01_axi_arid     : in    std_logic_vector(9 downto 0);
    s01_axi_araddr   : in    std_logic_vector(12 downto 0);
    s01_axi_arlen    : in    std_logic_vector(7 downto 0);
    s01_axi_arsize   : in    std_logic_vector(2 downto 0);
    s01_axi_arburst  : in    std_logic_vector(1 downto 0);
    s01_axi_arlock   : in    std_logic;
    s01_axi_arcache  : in    std_logic_vector(3 downto 0);
    s01_axi_arprot   : in    std_logic_vector(2 downto 0);
    s01_axi_arqos    : in    std_logic_vector(3 downto 0);
    s01_axi_arregion : in    std_logic_vector(3 downto 0);
    s01_axi_aruser   : in    std_logic_vector(9 downto 0);
    s01_axi_arvalid  : in    std_logic;
    s01_axi_arready  : out   std_logic;
    s01_axi_rid      : out   std_logic_vector(9 downto 0);
    s01_axi_rdata    : out   std_logic_vector(63 downto 0);
    s01_axi_rresp    : out   std_logic_vector(1 downto 0);
    s01_axi_rlast    : out   std_logic;
    s01_axi_ruser    : out   std_logic_vector(9 downto 0);
    s01_axi_rvalid   : out   std_logic;
    s01_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 2
    s02_axi_awid     : in    std_logic_vector(9 downto 0);
    s02_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s02_axi_awlen    : in    std_logic_vector(7 downto 0);
    s02_axi_awsize   : in    std_logic_vector(2 downto 0);
    s02_axi_awburst  : in    std_logic_vector(1 downto 0);
    s02_axi_awlock   : in    std_logic;
    s02_axi_awcache  : in    std_logic_vector(3 downto 0);
    s02_axi_awprot   : in    std_logic_vector(2 downto 0);
    s02_axi_awqos    : in    std_logic_vector(3 downto 0);
    s02_axi_awregion : in    std_logic_vector(3 downto 0);
    s02_axi_awuser   : in    std_logic_vector(9 downto 0);
    s02_axi_awvalid  : in    std_logic;
    s02_axi_awready  : out   std_logic;
    s02_axi_wdata    : in    std_logic_vector(63 downto 0);
    s02_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s02_axi_wlast    : in    std_logic;
    s02_axi_wuser    : in    std_logic_vector(9 downto 0);
    s02_axi_wvalid   : in    std_logic;
    s02_axi_wready   : out   std_logic;
    s02_axi_bid      : out   std_logic_vector(9 downto 0);
    s02_axi_bresp    : out   std_logic_vector(1 downto 0);
    s02_axi_buser    : out   std_logic_vector(9 downto 0);
    s02_axi_bvalid   : out   std_logic;
    s02_axi_bready   : in    std_logic;
    s02_axi_arid     : in    std_logic_vector(9 downto 0);
    s02_axi_araddr   : in    std_logic_vector(12 downto 0);
    s02_axi_arlen    : in    std_logic_vector(7 downto 0);
    s02_axi_arsize   : in    std_logic_vector(2 downto 0);
    s02_axi_arburst  : in    std_logic_vector(1 downto 0);
    s02_axi_arlock   : in    std_logic;
    s02_axi_arcache  : in    std_logic_vector(3 downto 0);
    s02_axi_arprot   : in    std_logic_vector(2 downto 0);
    s02_axi_arqos    : in    std_logic_vector(3 downto 0);
    s02_axi_arregion : in    std_logic_vector(3 downto 0);
    s02_axi_aruser   : in    std_logic_vector(9 downto 0);
    s02_axi_arvalid  : in    std_logic;
    s02_axi_arready  : out   std_logic;
    s02_axi_rid      : out   std_logic_vector(9 downto 0);
    s02_axi_rdata    : out   std_logic_vector(63 downto 0);
    s02_axi_rresp    : out   std_logic_vector(1 downto 0);
    s02_axi_rlast    : out   std_logic;
    s02_axi_ruser    : out   std_logic_vector(9 downto 0);
    s02_axi_rvalid   : out   std_logic;
    s02_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 3
    s03_axi_awid     : in    std_logic_vector(9 downto 0);
    s03_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s03_axi_awlen    : in    std_logic_vector(7 downto 0);
    s03_axi_awsize   : in    std_logic_vector(2 downto 0);
    s03_axi_awburst  : in    std_logic_vector(1 downto 0);
    s03_axi_awlock   : in    std_logic;
    s03_axi_awcache  : in    std_logic_vector(3 downto 0);
    s03_axi_awprot   : in    std_logic_vector(2 downto 0);
    s03_axi_awqos    : in    std_logic_vector(3 downto 0);
    s03_axi_awregion : in    std_logic_vector(3 downto 0);
    s03_axi_awuser   : in    std_logic_vector(9 downto 0);
    s03_axi_awvalid  : in    std_logic;
    s03_axi_awready  : out   std_logic;
    s03_axi_wdata    : in    std_logic_vector(63 downto 0);
    s03_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s03_axi_wlast    : in    std_logic;
    s03_axi_wuser    : in    std_logic_vector(9 downto 0);
    s03_axi_wvalid   : in    std_logic;
    s03_axi_wready   : out   std_logic;
    s03_axi_bid      : out   std_logic_vector(9 downto 0);
    s03_axi_bresp    : out   std_logic_vector(1 downto 0);
    s03_axi_buser    : out   std_logic_vector(9 downto 0);
    s03_axi_bvalid   : out   std_logic;
    s03_axi_bready   : in    std_logic;
    s03_axi_arid     : in    std_logic_vector(9 downto 0);
    s03_axi_araddr   : in    std_logic_vector(12 downto 0);
    s03_axi_arlen    : in    std_logic_vector(7 downto 0);
    s03_axi_arsize   : in    std_logic_vector(2 downto 0);
    s03_axi_arburst  : in    std_logic_vector(1 downto 0);
    s03_axi_arlock   : in    std_logic;
    s03_axi_arcache  : in    std_logic_vector(3 downto 0);
    s03_axi_arprot   : in    std_logic_vector(2 downto 0);
    s03_axi_arqos    : in    std_logic_vector(3 downto 0);
    s03_axi_arregion : in    std_logic_vector(3 downto 0);
    s03_axi_aruser   : in    std_logic_vector(9 downto 0);
    s03_axi_arvalid  : in    std_logic;
    s03_axi_arready  : out   std_logic;
    s03_axi_rid      : out   std_logic_vector(9 downto 0);
    s03_axi_rdata    : out   std_logic_vector(63 downto 0);
    s03_axi_rresp    : out   std_logic_vector(1 downto 0);
    s03_axi_rlast    : out   std_logic;
    s03_axi_ruser    : out   std_logic_vector(9 downto 0);
    s03_axi_rvalid   : out   std_logic;
    s03_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 4
    s04_axi_awid     : in    std_logic_vector(9 downto 0);
    s04_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s04_axi_awlen    : in    std_logic_vector(7 downto 0);
    s04_axi_awsize   : in    std_logic_vector(2 downto 0);
    s04_axi_awburst  : in    std_logic_vector(1 downto 0);
    s04_axi_awlock   : in    std_logic;
    s04_axi_awcache  : in    std_logic_vector(3 downto 0);
    s04_axi_awprot   : in    std_logic_vector(2 downto 0);
    s04_axi_awqos    : in    std_logic_vector(3 downto 0);
    s04_axi_awregion : in    std_logic_vector(3 downto 0);
    s04_axi_awuser   : in    std_logic_vector(9 downto 0);
    s04_axi_awvalid  : in    std_logic;
    s04_axi_awready  : out   std_logic;
    s04_axi_wdata    : in    std_logic_vector(63 downto 0);
    s04_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s04_axi_wlast    : in    std_logic;
    s04_axi_wuser    : in    std_logic_vector(9 downto 0);
    s04_axi_wvalid   : in    std_logic;
    s04_axi_wready   : out   std_logic;
    s04_axi_bid      : out   std_logic_vector(9 downto 0);
    s04_axi_bresp    : out   std_logic_vector(1 downto 0);
    s04_axi_buser    : out   std_logic_vector(9 downto 0);
    s04_axi_bvalid   : out   std_logic;
    s04_axi_bready   : in    std_logic;
    s04_axi_arid     : in    std_logic_vector(9 downto 0);
    s04_axi_araddr   : in    std_logic_vector(12 downto 0);
    s04_axi_arlen    : in    std_logic_vector(7 downto 0);
    s04_axi_arsize   : in    std_logic_vector(2 downto 0);
    s04_axi_arburst  : in    std_logic_vector(1 downto 0);
    s04_axi_arlock   : in    std_logic;
    s04_axi_arcache  : in    std_logic_vector(3 downto 0);
    s04_axi_arprot   : in    std_logic_vector(2 downto 0);
    s04_axi_arqos    : in    std_logic_vector(3 downto 0);
    s04_axi_arregion : in    std_logic_vector(3 downto 0);
    s04_axi_aruser   : in    std_logic_vector(9 downto 0);
    s04_axi_arvalid  : in    std_logic;
    s04_axi_arready  : out   std_logic;
    s04_axi_rid      : out   std_logic_vector(9 downto 0);
    s04_axi_rdata    : out   std_logic_vector(63 downto 0);
    s04_axi_rresp    : out   std_logic_vector(1 downto 0);
    s04_axi_rlast    : out   std_logic;
    s04_axi_ruser    : out   std_logic_vector(9 downto 0);
    s04_axi_rvalid   : out   std_logic;
    s04_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 5
    s05_axi_awid     : in    std_logic_vector(9 downto 0);
    s05_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s05_axi_awlen    : in    std_logic_vector(7 downto 0);
    s05_axi_awsize   : in    std_logic_vector(2 downto 0);
    s05_axi_awburst  : in    std_logic_vector(1 downto 0);
    s05_axi_awlock   : in    std_logic;
    s05_axi_awcache  : in    std_logic_vector(3 downto 0);
    s05_axi_awprot   : in    std_logic_vector(2 downto 0);
    s05_axi_awqos    : in    std_logic_vector(3 downto 0);
    s05_axi_awregion : in    std_logic_vector(3 downto 0);
    s05_axi_awuser   : in    std_logic_vector(9 downto 0);
    s05_axi_awvalid  : in    std_logic;
    s05_axi_awready  : out   std_logic;
    s05_axi_wdata    : in    std_logic_vector(63 downto 0);
    s05_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s05_axi_wlast    : in    std_logic;
    s05_axi_wuser    : in    std_logic_vector(9 downto 0);
    s05_axi_wvalid   : in    std_logic;
    s05_axi_wready   : out   std_logic;
    s05_axi_bid      : out   std_logic_vector(9 downto 0);
    s05_axi_bresp    : out   std_logic_vector(1 downto 0);
    s05_axi_buser    : out   std_logic_vector(9 downto 0);
    s05_axi_bvalid   : out   std_logic;
    s05_axi_bready   : in    std_logic;
    s05_axi_arid     : in    std_logic_vector(9 downto 0);
    s05_axi_araddr   : in    std_logic_vector(12 downto 0);
    s05_axi_arlen    : in    std_logic_vector(7 downto 0);
    s05_axi_arsize   : in    std_logic_vector(2 downto 0);
    s05_axi_arburst  : in    std_logic_vector(1 downto 0);
    s05_axi_arlock   : in    std_logic;
    s05_axi_arcache  : in    std_logic_vector(3 downto 0);
    s05_axi_arprot   : in    std_logic_vector(2 downto 0);
    s05_axi_arqos    : in    std_logic_vector(3 downto 0);
    s05_axi_arregion : in    std_logic_vector(3 downto 0);
    s05_axi_aruser   : in    std_logic_vector(9 downto 0);
    s05_axi_arvalid  : in    std_logic;
    s05_axi_arready  : out   std_logic;
    s05_axi_rid      : out   std_logic_vector(9 downto 0);
    s05_axi_rdata    : out   std_logic_vector(63 downto 0);
    s05_axi_rresp    : out   std_logic_vector(1 downto 0);
    s05_axi_rlast    : out   std_logic;
    s05_axi_ruser    : out   std_logic_vector(9 downto 0);
    s05_axi_rvalid   : out   std_logic;
    s05_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 6
    s06_axi_awid     : in    std_logic_vector(9 downto 0);
    s06_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s06_axi_awlen    : in    std_logic_vector(7 downto 0);
    s06_axi_awsize   : in    std_logic_vector(2 downto 0);
    s06_axi_awburst  : in    std_logic_vector(1 downto 0);
    s06_axi_awlock   : in    std_logic;
    s06_axi_awcache  : in    std_logic_vector(3 downto 0);
    s06_axi_awprot   : in    std_logic_vector(2 downto 0);
    s06_axi_awqos    : in    std_logic_vector(3 downto 0);
    s06_axi_awregion : in    std_logic_vector(3 downto 0);
    s06_axi_awuser   : in    std_logic_vector(9 downto 0);
    s06_axi_awvalid  : in    std_logic;
    s06_axi_awready  : out   std_logic;
    s06_axi_wdata    : in    std_logic_vector(63 downto 0);
    s06_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s06_axi_wlast    : in    std_logic;
    s06_axi_wuser    : in    std_logic_vector(9 downto 0);
    s06_axi_wvalid   : in    std_logic;
    s06_axi_wready   : out   std_logic;
    s06_axi_bid      : out   std_logic_vector(9 downto 0);
    s06_axi_bresp    : out   std_logic_vector(1 downto 0);
    s06_axi_buser    : out   std_logic_vector(9 downto 0);
    s06_axi_bvalid   : out   std_logic;
    s06_axi_bready   : in    std_logic;
    s06_axi_arid     : in    std_logic_vector(9 downto 0);
    s06_axi_araddr   : in    std_logic_vector(12 downto 0);
    s06_axi_arlen    : in    std_logic_vector(7 downto 0);
    s06_axi_arsize   : in    std_logic_vector(2 downto 0);
    s06_axi_arburst  : in    std_logic_vector(1 downto 0);
    s06_axi_arlock   : in    std_logic;
    s06_axi_arcache  : in    std_logic_vector(3 downto 0);
    s06_axi_arprot   : in    std_logic_vector(2 downto 0);
    s06_axi_arqos    : in    std_logic_vector(3 downto 0);
    s06_axi_arregion : in    std_logic_vector(3 downto 0);
    s06_axi_aruser   : in    std_logic_vector(9 downto 0);
    s06_axi_arvalid  : in    std_logic;
    s06_axi_arready  : out   std_logic;
    s06_axi_rid      : out   std_logic_vector(9 downto 0);
    s06_axi_rdata    : out   std_logic_vector(63 downto 0);
    s06_axi_rresp    : out   std_logic_vector(1 downto 0);
    s06_axi_rlast    : out   std_logic;
    s06_axi_ruser    : out   std_logic_vector(9 downto 0);
    s06_axi_rvalid   : out   std_logic;
    s06_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 7
    s07_axi_awid     : in    std_logic_vector(9 downto 0);
    s07_axi_awaddr   : in    std_logic_vector(12 downto 0);
    s07_axi_awlen    : in    std_logic_vector(7 downto 0);
    s07_axi_awsize   : in    std_logic_vector(2 downto 0);
    s07_axi_awburst  : in    std_logic_vector(1 downto 0);
    s07_axi_awlock   : in    std_logic;
    s07_axi_awcache  : in    std_logic_vector(3 downto 0);
    s07_axi_awprot   : in    std_logic_vector(2 downto 0);
    s07_axi_awqos    : in    std_logic_vector(3 downto 0);
    s07_axi_awregion : in    std_logic_vector(3 downto 0);
    s07_axi_awuser   : in    std_logic_vector(9 downto 0);
    s07_axi_awvalid  : in    std_logic;
    s07_axi_awready  : out   std_logic;
    s07_axi_wdata    : in    std_logic_vector(63 downto 0);
    s07_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s07_axi_wlast    : in    std_logic;
    s07_axi_wuser    : in    std_logic_vector(9 downto 0);
    s07_axi_wvalid   : in    std_logic;
    s07_axi_wready   : out   std_logic;
    s07_axi_bid      : out   std_logic_vector(9 downto 0);
    s07_axi_bresp    : out   std_logic_vector(1 downto 0);
    s07_axi_buser    : out   std_logic_vector(9 downto 0);
    s07_axi_bvalid   : out   std_logic;
    s07_axi_bready   : in    std_logic;
    s07_axi_arid     : in    std_logic_vector(9 downto 0);
    s07_axi_araddr   : in    std_logic_vector(12 downto 0);
    s07_axi_arlen    : in    std_logic_vector(7 downto 0);
    s07_axi_arsize   : in    std_logic_vector(2 downto 0);
    s07_axi_arburst  : in    std_logic_vector(1 downto 0);
    s07_axi_arlock   : in    std_logic;
    s07_axi_arcache  : in    std_logic_vector(3 downto 0);
    s07_axi_arprot   : in    std_logic_vector(2 downto 0);
    s07_axi_arqos    : in    std_logic_vector(3 downto 0);
    s07_axi_arregion : in    std_logic_vector(3 downto 0);
    s07_axi_aruser   : in    std_logic_vector(9 downto 0);
    s07_axi_arvalid  : in    std_logic;
    s07_axi_arready  : out   std_logic;
    s07_axi_rid      : out   std_logic_vector(9 downto 0);
    s07_axi_rdata    : out   std_logic_vector(63 downto 0);
    s07_axi_rresp    : out   std_logic_vector(1 downto 0);
    s07_axi_rlast    : out   std_logic;
    s07_axi_ruser    : out   std_logic_vector(9 downto 0);
    s07_axi_rvalid   : out   std_logic;
    s07_axi_rready   : in    std_logic
  );
end peripheral_mpram_axi4_vhdl;

architecture rtl of peripheral_mpram_axi4_vhdl is -- Connect the packaged interfaces to the per-core RAM controller.

begin

  -- Each port accesses its own 8 KiB bank.
  u_peripheral : entity work.peripheral_mpram_axi4 -- Bind the packed AXI ports to the per-core memory controller.
    generic map (
      AXI_ADDR_WIDTH => 13,
      CORES_PER_TILE => 8
    )
    port map (
      clk_i            => aclk,
      rst_ni           => aresetn,
      axi_aw_id(0)     => s00_axi_awid,
      axi_aw_id(1)     => s01_axi_awid,
      axi_aw_id(2)     => s02_axi_awid,
      axi_aw_id(3)     => s03_axi_awid,
      axi_aw_id(4)     => s04_axi_awid,
      axi_aw_id(5)     => s05_axi_awid,
      axi_aw_id(6)     => s06_axi_awid,
      axi_aw_id(7)     => s07_axi_awid,
      axi_aw_addr(0)   => s00_axi_awaddr,
      axi_aw_addr(1)   => s01_axi_awaddr,
      axi_aw_addr(2)   => s02_axi_awaddr,
      axi_aw_addr(3)   => s03_axi_awaddr,
      axi_aw_addr(4)   => s04_axi_awaddr,
      axi_aw_addr(5)   => s05_axi_awaddr,
      axi_aw_addr(6)   => s06_axi_awaddr,
      axi_aw_addr(7)   => s07_axi_awaddr,
      axi_aw_len(0)    => s00_axi_awlen,
      axi_aw_len(1)    => s01_axi_awlen,
      axi_aw_len(2)    => s02_axi_awlen,
      axi_aw_len(3)    => s03_axi_awlen,
      axi_aw_len(4)    => s04_axi_awlen,
      axi_aw_len(5)    => s05_axi_awlen,
      axi_aw_len(6)    => s06_axi_awlen,
      axi_aw_len(7)    => s07_axi_awlen,
      axi_aw_size(0)   => s00_axi_awsize,
      axi_aw_size(1)   => s01_axi_awsize,
      axi_aw_size(2)   => s02_axi_awsize,
      axi_aw_size(3)   => s03_axi_awsize,
      axi_aw_size(4)   => s04_axi_awsize,
      axi_aw_size(5)   => s05_axi_awsize,
      axi_aw_size(6)   => s06_axi_awsize,
      axi_aw_size(7)   => s07_axi_awsize,
      axi_aw_burst(0)  => s00_axi_awburst,
      axi_aw_burst(1)  => s01_axi_awburst,
      axi_aw_burst(2)  => s02_axi_awburst,
      axi_aw_burst(3)  => s03_axi_awburst,
      axi_aw_burst(4)  => s04_axi_awburst,
      axi_aw_burst(5)  => s05_axi_awburst,
      axi_aw_burst(6)  => s06_axi_awburst,
      axi_aw_burst(7)  => s07_axi_awburst,
      axi_aw_lock(0)   => s00_axi_awlock,
      axi_aw_lock(1)   => s01_axi_awlock,
      axi_aw_lock(2)   => s02_axi_awlock,
      axi_aw_lock(3)   => s03_axi_awlock,
      axi_aw_lock(4)   => s04_axi_awlock,
      axi_aw_lock(5)   => s05_axi_awlock,
      axi_aw_lock(6)   => s06_axi_awlock,
      axi_aw_lock(7)   => s07_axi_awlock,
      axi_aw_cache(0)  => s00_axi_awcache,
      axi_aw_cache(1)  => s01_axi_awcache,
      axi_aw_cache(2)  => s02_axi_awcache,
      axi_aw_cache(3)  => s03_axi_awcache,
      axi_aw_cache(4)  => s04_axi_awcache,
      axi_aw_cache(5)  => s05_axi_awcache,
      axi_aw_cache(6)  => s06_axi_awcache,
      axi_aw_cache(7)  => s07_axi_awcache,
      axi_aw_prot(0)   => s00_axi_awprot,
      axi_aw_prot(1)   => s01_axi_awprot,
      axi_aw_prot(2)   => s02_axi_awprot,
      axi_aw_prot(3)   => s03_axi_awprot,
      axi_aw_prot(4)   => s04_axi_awprot,
      axi_aw_prot(5)   => s05_axi_awprot,
      axi_aw_prot(6)   => s06_axi_awprot,
      axi_aw_prot(7)   => s07_axi_awprot,
      axi_aw_qos(0)    => s00_axi_awqos,
      axi_aw_qos(1)    => s01_axi_awqos,
      axi_aw_qos(2)    => s02_axi_awqos,
      axi_aw_qos(3)    => s03_axi_awqos,
      axi_aw_qos(4)    => s04_axi_awqos,
      axi_aw_qos(5)    => s05_axi_awqos,
      axi_aw_qos(6)    => s06_axi_awqos,
      axi_aw_qos(7)    => s07_axi_awqos,
      axi_aw_region(0) => s00_axi_awregion,
      axi_aw_region(1) => s01_axi_awregion,
      axi_aw_region(2) => s02_axi_awregion,
      axi_aw_region(3) => s03_axi_awregion,
      axi_aw_region(4) => s04_axi_awregion,
      axi_aw_region(5) => s05_axi_awregion,
      axi_aw_region(6) => s06_axi_awregion,
      axi_aw_region(7) => s07_axi_awregion,
      axi_aw_user(0)   => s00_axi_awuser,
      axi_aw_user(1)   => s01_axi_awuser,
      axi_aw_user(2)   => s02_axi_awuser,
      axi_aw_user(3)   => s03_axi_awuser,
      axi_aw_user(4)   => s04_axi_awuser,
      axi_aw_user(5)   => s05_axi_awuser,
      axi_aw_user(6)   => s06_axi_awuser,
      axi_aw_user(7)   => s07_axi_awuser,
      axi_aw_valid(0)  => s00_axi_awvalid,
      axi_aw_valid(1)  => s01_axi_awvalid,
      axi_aw_valid(2)  => s02_axi_awvalid,
      axi_aw_valid(3)  => s03_axi_awvalid,
      axi_aw_valid(4)  => s04_axi_awvalid,
      axi_aw_valid(5)  => s05_axi_awvalid,
      axi_aw_valid(6)  => s06_axi_awvalid,
      axi_aw_valid(7)  => s07_axi_awvalid,
      axi_aw_ready(0)  => s00_axi_awready,
      axi_aw_ready(1)  => s01_axi_awready,
      axi_aw_ready(2)  => s02_axi_awready,
      axi_aw_ready(3)  => s03_axi_awready,
      axi_aw_ready(4)  => s04_axi_awready,
      axi_aw_ready(5)  => s05_axi_awready,
      axi_aw_ready(6)  => s06_axi_awready,
      axi_aw_ready(7)  => s07_axi_awready,
      axi_ar_id(0)     => s00_axi_arid,
      axi_ar_id(1)     => s01_axi_arid,
      axi_ar_id(2)     => s02_axi_arid,
      axi_ar_id(3)     => s03_axi_arid,
      axi_ar_id(4)     => s04_axi_arid,
      axi_ar_id(5)     => s05_axi_arid,
      axi_ar_id(6)     => s06_axi_arid,
      axi_ar_id(7)     => s07_axi_arid,
      axi_ar_addr(0)   => s00_axi_araddr,
      axi_ar_addr(1)   => s01_axi_araddr,
      axi_ar_addr(2)   => s02_axi_araddr,
      axi_ar_addr(3)   => s03_axi_araddr,
      axi_ar_addr(4)   => s04_axi_araddr,
      axi_ar_addr(5)   => s05_axi_araddr,
      axi_ar_addr(6)   => s06_axi_araddr,
      axi_ar_addr(7)   => s07_axi_araddr,
      axi_ar_len(0)    => s00_axi_arlen,
      axi_ar_len(1)    => s01_axi_arlen,
      axi_ar_len(2)    => s02_axi_arlen,
      axi_ar_len(3)    => s03_axi_arlen,
      axi_ar_len(4)    => s04_axi_arlen,
      axi_ar_len(5)    => s05_axi_arlen,
      axi_ar_len(6)    => s06_axi_arlen,
      axi_ar_len(7)    => s07_axi_arlen,
      axi_ar_size(0)   => s00_axi_arsize,
      axi_ar_size(1)   => s01_axi_arsize,
      axi_ar_size(2)   => s02_axi_arsize,
      axi_ar_size(3)   => s03_axi_arsize,
      axi_ar_size(4)   => s04_axi_arsize,
      axi_ar_size(5)   => s05_axi_arsize,
      axi_ar_size(6)   => s06_axi_arsize,
      axi_ar_size(7)   => s07_axi_arsize,
      axi_ar_burst(0)  => s00_axi_arburst,
      axi_ar_burst(1)  => s01_axi_arburst,
      axi_ar_burst(2)  => s02_axi_arburst,
      axi_ar_burst(3)  => s03_axi_arburst,
      axi_ar_burst(4)  => s04_axi_arburst,
      axi_ar_burst(5)  => s05_axi_arburst,
      axi_ar_burst(6)  => s06_axi_arburst,
      axi_ar_burst(7)  => s07_axi_arburst,
      axi_ar_lock(0)   => s00_axi_arlock,
      axi_ar_lock(1)   => s01_axi_arlock,
      axi_ar_lock(2)   => s02_axi_arlock,
      axi_ar_lock(3)   => s03_axi_arlock,
      axi_ar_lock(4)   => s04_axi_arlock,
      axi_ar_lock(5)   => s05_axi_arlock,
      axi_ar_lock(6)   => s06_axi_arlock,
      axi_ar_lock(7)   => s07_axi_arlock,
      axi_ar_cache(0)  => s00_axi_arcache,
      axi_ar_cache(1)  => s01_axi_arcache,
      axi_ar_cache(2)  => s02_axi_arcache,
      axi_ar_cache(3)  => s03_axi_arcache,
      axi_ar_cache(4)  => s04_axi_arcache,
      axi_ar_cache(5)  => s05_axi_arcache,
      axi_ar_cache(6)  => s06_axi_arcache,
      axi_ar_cache(7)  => s07_axi_arcache,
      axi_ar_prot(0)   => s00_axi_arprot,
      axi_ar_prot(1)   => s01_axi_arprot,
      axi_ar_prot(2)   => s02_axi_arprot,
      axi_ar_prot(3)   => s03_axi_arprot,
      axi_ar_prot(4)   => s04_axi_arprot,
      axi_ar_prot(5)   => s05_axi_arprot,
      axi_ar_prot(6)   => s06_axi_arprot,
      axi_ar_prot(7)   => s07_axi_arprot,
      axi_ar_qos(0)    => s00_axi_arqos,
      axi_ar_qos(1)    => s01_axi_arqos,
      axi_ar_qos(2)    => s02_axi_arqos,
      axi_ar_qos(3)    => s03_axi_arqos,
      axi_ar_qos(4)    => s04_axi_arqos,
      axi_ar_qos(5)    => s05_axi_arqos,
      axi_ar_qos(6)    => s06_axi_arqos,
      axi_ar_qos(7)    => s07_axi_arqos,
      axi_ar_region(0) => s00_axi_arregion,
      axi_ar_region(1) => s01_axi_arregion,
      axi_ar_region(2) => s02_axi_arregion,
      axi_ar_region(3) => s03_axi_arregion,
      axi_ar_region(4) => s04_axi_arregion,
      axi_ar_region(5) => s05_axi_arregion,
      axi_ar_region(6) => s06_axi_arregion,
      axi_ar_region(7) => s07_axi_arregion,
      axi_ar_user(0)   => s00_axi_aruser,
      axi_ar_user(1)   => s01_axi_aruser,
      axi_ar_user(2)   => s02_axi_aruser,
      axi_ar_user(3)   => s03_axi_aruser,
      axi_ar_user(4)   => s04_axi_aruser,
      axi_ar_user(5)   => s05_axi_aruser,
      axi_ar_user(6)   => s06_axi_aruser,
      axi_ar_user(7)   => s07_axi_aruser,
      axi_ar_valid(0)  => s00_axi_arvalid,
      axi_ar_valid(1)  => s01_axi_arvalid,
      axi_ar_valid(2)  => s02_axi_arvalid,
      axi_ar_valid(3)  => s03_axi_arvalid,
      axi_ar_valid(4)  => s04_axi_arvalid,
      axi_ar_valid(5)  => s05_axi_arvalid,
      axi_ar_valid(6)  => s06_axi_arvalid,
      axi_ar_valid(7)  => s07_axi_arvalid,
      axi_ar_ready(0)  => s00_axi_arready,
      axi_ar_ready(1)  => s01_axi_arready,
      axi_ar_ready(2)  => s02_axi_arready,
      axi_ar_ready(3)  => s03_axi_arready,
      axi_ar_ready(4)  => s04_axi_arready,
      axi_ar_ready(5)  => s05_axi_arready,
      axi_ar_ready(6)  => s06_axi_arready,
      axi_ar_ready(7)  => s07_axi_arready,
      axi_w_data(0)    => s00_axi_wdata,
      axi_w_data(1)    => s01_axi_wdata,
      axi_w_data(2)    => s02_axi_wdata,
      axi_w_data(3)    => s03_axi_wdata,
      axi_w_data(4)    => s04_axi_wdata,
      axi_w_data(5)    => s05_axi_wdata,
      axi_w_data(6)    => s06_axi_wdata,
      axi_w_data(7)    => s07_axi_wdata,
      axi_w_strb(0)    => s00_axi_wstrb,
      axi_w_strb(1)    => s01_axi_wstrb,
      axi_w_strb(2)    => s02_axi_wstrb,
      axi_w_strb(3)    => s03_axi_wstrb,
      axi_w_strb(4)    => s04_axi_wstrb,
      axi_w_strb(5)    => s05_axi_wstrb,
      axi_w_strb(6)    => s06_axi_wstrb,
      axi_w_strb(7)    => s07_axi_wstrb,
      axi_w_last(0)    => s00_axi_wlast,
      axi_w_last(1)    => s01_axi_wlast,
      axi_w_last(2)    => s02_axi_wlast,
      axi_w_last(3)    => s03_axi_wlast,
      axi_w_last(4)    => s04_axi_wlast,
      axi_w_last(5)    => s05_axi_wlast,
      axi_w_last(6)    => s06_axi_wlast,
      axi_w_last(7)    => s07_axi_wlast,
      axi_w_user(0)    => s00_axi_wuser,
      axi_w_user(1)    => s01_axi_wuser,
      axi_w_user(2)    => s02_axi_wuser,
      axi_w_user(3)    => s03_axi_wuser,
      axi_w_user(4)    => s04_axi_wuser,
      axi_w_user(5)    => s05_axi_wuser,
      axi_w_user(6)    => s06_axi_wuser,
      axi_w_user(7)    => s07_axi_wuser,
      axi_w_valid(0)   => s00_axi_wvalid,
      axi_w_valid(1)   => s01_axi_wvalid,
      axi_w_valid(2)   => s02_axi_wvalid,
      axi_w_valid(3)   => s03_axi_wvalid,
      axi_w_valid(4)   => s04_axi_wvalid,
      axi_w_valid(5)   => s05_axi_wvalid,
      axi_w_valid(6)   => s06_axi_wvalid,
      axi_w_valid(7)   => s07_axi_wvalid,
      axi_w_ready(0)   => s00_axi_wready,
      axi_w_ready(1)   => s01_axi_wready,
      axi_w_ready(2)   => s02_axi_wready,
      axi_w_ready(3)   => s03_axi_wready,
      axi_w_ready(4)   => s04_axi_wready,
      axi_w_ready(5)   => s05_axi_wready,
      axi_w_ready(6)   => s06_axi_wready,
      axi_w_ready(7)   => s07_axi_wready,
      axi_r_id(0)      => s00_axi_rid,
      axi_r_id(1)      => s01_axi_rid,
      axi_r_id(2)      => s02_axi_rid,
      axi_r_id(3)      => s03_axi_rid,
      axi_r_id(4)      => s04_axi_rid,
      axi_r_id(5)      => s05_axi_rid,
      axi_r_id(6)      => s06_axi_rid,
      axi_r_id(7)      => s07_axi_rid,
      axi_r_data(0)    => s00_axi_rdata,
      axi_r_data(1)    => s01_axi_rdata,
      axi_r_data(2)    => s02_axi_rdata,
      axi_r_data(3)    => s03_axi_rdata,
      axi_r_data(4)    => s04_axi_rdata,
      axi_r_data(5)    => s05_axi_rdata,
      axi_r_data(6)    => s06_axi_rdata,
      axi_r_data(7)    => s07_axi_rdata,
      axi_r_resp(0)    => s00_axi_rresp,
      axi_r_resp(1)    => s01_axi_rresp,
      axi_r_resp(2)    => s02_axi_rresp,
      axi_r_resp(3)    => s03_axi_rresp,
      axi_r_resp(4)    => s04_axi_rresp,
      axi_r_resp(5)    => s05_axi_rresp,
      axi_r_resp(6)    => s06_axi_rresp,
      axi_r_resp(7)    => s07_axi_rresp,
      axi_r_last(0)    => s00_axi_rlast,
      axi_r_last(1)    => s01_axi_rlast,
      axi_r_last(2)    => s02_axi_rlast,
      axi_r_last(3)    => s03_axi_rlast,
      axi_r_last(4)    => s04_axi_rlast,
      axi_r_last(5)    => s05_axi_rlast,
      axi_r_last(6)    => s06_axi_rlast,
      axi_r_last(7)    => s07_axi_rlast,
      axi_r_user(0)    => s00_axi_ruser,
      axi_r_user(1)    => s01_axi_ruser,
      axi_r_user(2)    => s02_axi_ruser,
      axi_r_user(3)    => s03_axi_ruser,
      axi_r_user(4)    => s04_axi_ruser,
      axi_r_user(5)    => s05_axi_ruser,
      axi_r_user(6)    => s06_axi_ruser,
      axi_r_user(7)    => s07_axi_ruser,
      axi_r_valid(0)   => s00_axi_rvalid,
      axi_r_valid(1)   => s01_axi_rvalid,
      axi_r_valid(2)   => s02_axi_rvalid,
      axi_r_valid(3)   => s03_axi_rvalid,
      axi_r_valid(4)   => s04_axi_rvalid,
      axi_r_valid(5)   => s05_axi_rvalid,
      axi_r_valid(6)   => s06_axi_rvalid,
      axi_r_valid(7)   => s07_axi_rvalid,
      axi_r_ready(0)   => s00_axi_rready,
      axi_r_ready(1)   => s01_axi_rready,
      axi_r_ready(2)   => s02_axi_rready,
      axi_r_ready(3)   => s03_axi_rready,
      axi_r_ready(4)   => s04_axi_rready,
      axi_r_ready(5)   => s05_axi_rready,
      axi_r_ready(6)   => s06_axi_rready,
      axi_r_ready(7)   => s07_axi_rready,
      axi_b_id(0)      => s00_axi_bid,
      axi_b_id(1)      => s01_axi_bid,
      axi_b_id(2)      => s02_axi_bid,
      axi_b_id(3)      => s03_axi_bid,
      axi_b_id(4)      => s04_axi_bid,
      axi_b_id(5)      => s05_axi_bid,
      axi_b_id(6)      => s06_axi_bid,
      axi_b_id(7)      => s07_axi_bid,
      axi_b_resp(0)    => s00_axi_bresp,
      axi_b_resp(1)    => s01_axi_bresp,
      axi_b_resp(2)    => s02_axi_bresp,
      axi_b_resp(3)    => s03_axi_bresp,
      axi_b_resp(4)    => s04_axi_bresp,
      axi_b_resp(5)    => s05_axi_bresp,
      axi_b_resp(6)    => s06_axi_bresp,
      axi_b_resp(7)    => s07_axi_bresp,
      axi_b_user(0)    => s00_axi_buser,
      axi_b_user(1)    => s01_axi_buser,
      axi_b_user(2)    => s02_axi_buser,
      axi_b_user(3)    => s03_axi_buser,
      axi_b_user(4)    => s04_axi_buser,
      axi_b_user(5)    => s05_axi_buser,
      axi_b_user(6)    => s06_axi_buser,
      axi_b_user(7)    => s07_axi_buser,
      axi_b_valid(0)   => s00_axi_bvalid,
      axi_b_valid(1)   => s01_axi_bvalid,
      axi_b_valid(2)   => s02_axi_bvalid,
      axi_b_valid(3)   => s03_axi_bvalid,
      axi_b_valid(4)   => s04_axi_bvalid,
      axi_b_valid(5)   => s05_axi_bvalid,
      axi_b_valid(6)   => s06_axi_bvalid,
      axi_b_valid(7)   => s07_axi_bvalid,
      axi_b_ready(0)   => s00_axi_bready,
      axi_b_ready(1)   => s01_axi_bready,
      axi_b_ready(2)   => s02_axi_bready,
      axi_b_ready(3)   => s03_axi_bready,
      axi_b_ready(4)   => s04_axi_bready,
      axi_b_ready(5)   => s05_axi_bready,
      axi_b_ready(6)   => s06_axi_bready,
      axi_b_ready(7)   => s07_axi_bready
    );

end rtl;
