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
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
use ieee.std_logic_1164.all;

entity peripheral_mpram_wb_vhdl is
  port (
    -- Common and peripheral signals
    wb_clk_i                  : in  std_logic;
    wb_rst_i                  : in  std_logic;

    -- Wishbone slave interface 0
    s00_wb_adr                : in  std_logic_vector(7 downto 0);
    s00_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s00_wb_sel                : in  std_logic_vector(3 downto 0);
    s00_wb_we                 : in  std_logic;
    s00_wb_bte                : in  std_logic_vector(1 downto 0);
    s00_wb_cti                : in  std_logic_vector(2 downto 0);
    s00_wb_cyc                : in  std_logic;
    s00_wb_stb                : in  std_logic;
    s00_wb_ack                : out std_logic;
    s00_wb_err                : out std_logic;
    s00_wb_dat_miso           : out std_logic_vector(31 downto 0);

    -- Wishbone slave interface 1
    s01_wb_adr                : in  std_logic_vector(7 downto 0);
    s01_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s01_wb_sel                : in  std_logic_vector(3 downto 0);
    s01_wb_we                 : in  std_logic;
    s01_wb_bte                : in  std_logic_vector(1 downto 0);
    s01_wb_cti                : in  std_logic_vector(2 downto 0);
    s01_wb_cyc                : in  std_logic;
    s01_wb_stb                : in  std_logic;
    s01_wb_ack                : out std_logic;
    s01_wb_err                : out std_logic;
    s01_wb_dat_miso           : out std_logic_vector(31 downto 0);

    -- Wishbone slave interface 2
    s02_wb_adr                : in  std_logic_vector(7 downto 0);
    s02_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s02_wb_sel                : in  std_logic_vector(3 downto 0);
    s02_wb_we                 : in  std_logic;
    s02_wb_bte                : in  std_logic_vector(1 downto 0);
    s02_wb_cti                : in  std_logic_vector(2 downto 0);
    s02_wb_cyc                : in  std_logic;
    s02_wb_stb                : in  std_logic;
    s02_wb_ack                : out std_logic;
    s02_wb_err                : out std_logic;
    s02_wb_dat_miso           : out std_logic_vector(31 downto 0);

    -- Wishbone slave interface 3
    s03_wb_adr                : in  std_logic_vector(7 downto 0);
    s03_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s03_wb_sel                : in  std_logic_vector(3 downto 0);
    s03_wb_we                 : in  std_logic;
    s03_wb_bte                : in  std_logic_vector(1 downto 0);
    s03_wb_cti                : in  std_logic_vector(2 downto 0);
    s03_wb_cyc                : in  std_logic;
    s03_wb_stb                : in  std_logic;
    s03_wb_ack                : out std_logic;
    s03_wb_err                : out std_logic;
    s03_wb_dat_miso           : out std_logic_vector(31 downto 0);

    -- Wishbone slave interface 4
    s04_wb_adr                : in  std_logic_vector(7 downto 0);
    s04_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s04_wb_sel                : in  std_logic_vector(3 downto 0);
    s04_wb_we                 : in  std_logic;
    s04_wb_bte                : in  std_logic_vector(1 downto 0);
    s04_wb_cti                : in  std_logic_vector(2 downto 0);
    s04_wb_cyc                : in  std_logic;
    s04_wb_stb                : in  std_logic;
    s04_wb_ack                : out std_logic;
    s04_wb_err                : out std_logic;
    s04_wb_dat_miso           : out std_logic_vector(31 downto 0);

    -- Wishbone slave interface 5
    s05_wb_adr                : in  std_logic_vector(7 downto 0);
    s05_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s05_wb_sel                : in  std_logic_vector(3 downto 0);
    s05_wb_we                 : in  std_logic;
    s05_wb_bte                : in  std_logic_vector(1 downto 0);
    s05_wb_cti                : in  std_logic_vector(2 downto 0);
    s05_wb_cyc                : in  std_logic;
    s05_wb_stb                : in  std_logic;
    s05_wb_ack                : out std_logic;
    s05_wb_err                : out std_logic;
    s05_wb_dat_miso           : out std_logic_vector(31 downto 0);

    -- Wishbone slave interface 6
    s06_wb_adr                : in  std_logic_vector(7 downto 0);
    s06_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s06_wb_sel                : in  std_logic_vector(3 downto 0);
    s06_wb_we                 : in  std_logic;
    s06_wb_bte                : in  std_logic_vector(1 downto 0);
    s06_wb_cti                : in  std_logic_vector(2 downto 0);
    s06_wb_cyc                : in  std_logic;
    s06_wb_stb                : in  std_logic;
    s06_wb_ack                : out std_logic;
    s06_wb_err                : out std_logic;
    s06_wb_dat_miso           : out std_logic_vector(31 downto 0);

    -- Wishbone slave interface 7
    s07_wb_adr                : in  std_logic_vector(7 downto 0);
    s07_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s07_wb_sel                : in  std_logic_vector(3 downto 0);
    s07_wb_we                 : in  std_logic;
    s07_wb_bte                : in  std_logic_vector(1 downto 0);
    s07_wb_cti                : in  std_logic_vector(2 downto 0);
    s07_wb_cyc                : in  std_logic;
    s07_wb_stb                : in  std_logic;
    s07_wb_ack                : out std_logic;
    s07_wb_err                : out std_logic;
    s07_wb_dat_miso           : out std_logic_vector(31 downto 0)
  );
end entity peripheral_mpram_wb_vhdl;

architecture rtl of peripheral_mpram_wb_vhdl is
begin

  u_peripheral : entity work.peripheral_mpram_wb
    port map (
      wb_clk_i                  => wb_clk_i,
      wb_rst_i                  => wb_rst_i,
      wb_adr_i(0)               => s00_wb_adr,
      wb_adr_i(1)               => s01_wb_adr,
      wb_adr_i(2)               => s02_wb_adr,
      wb_adr_i(3)               => s03_wb_adr,
      wb_adr_i(4)               => s04_wb_adr,
      wb_adr_i(5)               => s05_wb_adr,
      wb_adr_i(6)               => s06_wb_adr,
      wb_adr_i(7)               => s07_wb_adr,
      wb_dat_i(0)               => s00_wb_dat_mosi,
      wb_dat_i(1)               => s01_wb_dat_mosi,
      wb_dat_i(2)               => s02_wb_dat_mosi,
      wb_dat_i(3)               => s03_wb_dat_mosi,
      wb_dat_i(4)               => s04_wb_dat_mosi,
      wb_dat_i(5)               => s05_wb_dat_mosi,
      wb_dat_i(6)               => s06_wb_dat_mosi,
      wb_dat_i(7)               => s07_wb_dat_mosi,
      wb_sel_i(0)               => s00_wb_sel,
      wb_sel_i(1)               => s01_wb_sel,
      wb_sel_i(2)               => s02_wb_sel,
      wb_sel_i(3)               => s03_wb_sel,
      wb_sel_i(4)               => s04_wb_sel,
      wb_sel_i(5)               => s05_wb_sel,
      wb_sel_i(6)               => s06_wb_sel,
      wb_sel_i(7)               => s07_wb_sel,
      wb_we_i(0)                => s00_wb_we,
      wb_we_i(1)                => s01_wb_we,
      wb_we_i(2)                => s02_wb_we,
      wb_we_i(3)                => s03_wb_we,
      wb_we_i(4)                => s04_wb_we,
      wb_we_i(5)                => s05_wb_we,
      wb_we_i(6)                => s06_wb_we,
      wb_we_i(7)                => s07_wb_we,
      wb_bte_i(0)               => s00_wb_bte,
      wb_bte_i(1)               => s01_wb_bte,
      wb_bte_i(2)               => s02_wb_bte,
      wb_bte_i(3)               => s03_wb_bte,
      wb_bte_i(4)               => s04_wb_bte,
      wb_bte_i(5)               => s05_wb_bte,
      wb_bte_i(6)               => s06_wb_bte,
      wb_bte_i(7)               => s07_wb_bte,
      wb_cti_i(0)               => s00_wb_cti,
      wb_cti_i(1)               => s01_wb_cti,
      wb_cti_i(2)               => s02_wb_cti,
      wb_cti_i(3)               => s03_wb_cti,
      wb_cti_i(4)               => s04_wb_cti,
      wb_cti_i(5)               => s05_wb_cti,
      wb_cti_i(6)               => s06_wb_cti,
      wb_cti_i(7)               => s07_wb_cti,
      wb_cyc_i(0)               => s00_wb_cyc,
      wb_cyc_i(1)               => s01_wb_cyc,
      wb_cyc_i(2)               => s02_wb_cyc,
      wb_cyc_i(3)               => s03_wb_cyc,
      wb_cyc_i(4)               => s04_wb_cyc,
      wb_cyc_i(5)               => s05_wb_cyc,
      wb_cyc_i(6)               => s06_wb_cyc,
      wb_cyc_i(7)               => s07_wb_cyc,
      wb_stb_i(0)               => s00_wb_stb,
      wb_stb_i(1)               => s01_wb_stb,
      wb_stb_i(2)               => s02_wb_stb,
      wb_stb_i(3)               => s03_wb_stb,
      wb_stb_i(4)               => s04_wb_stb,
      wb_stb_i(5)               => s05_wb_stb,
      wb_stb_i(6)               => s06_wb_stb,
      wb_stb_i(7)               => s07_wb_stb,
      wb_ack_o(0)               => s00_wb_ack,
      wb_ack_o(1)               => s01_wb_ack,
      wb_ack_o(2)               => s02_wb_ack,
      wb_ack_o(3)               => s03_wb_ack,
      wb_ack_o(4)               => s04_wb_ack,
      wb_ack_o(5)               => s05_wb_ack,
      wb_ack_o(6)               => s06_wb_ack,
      wb_ack_o(7)               => s07_wb_ack,
      wb_err_o(0)               => s00_wb_err,
      wb_err_o(1)               => s01_wb_err,
      wb_err_o(2)               => s02_wb_err,
      wb_err_o(3)               => s03_wb_err,
      wb_err_o(4)               => s04_wb_err,
      wb_err_o(5)               => s05_wb_err,
      wb_err_o(6)               => s06_wb_err,
      wb_err_o(7)               => s07_wb_err,
      wb_dat_o(0)               => s00_wb_dat_miso,
      wb_dat_o(1)               => s01_wb_dat_miso,
      wb_dat_o(2)               => s02_wb_dat_miso,
      wb_dat_o(3)               => s03_wb_dat_miso,
      wb_dat_o(4)               => s04_wb_dat_miso,
      wb_dat_o(5)               => s05_wb_dat_miso,
      wb_dat_o(6)               => s06_wb_dat_miso,
      wb_dat_o(7)               => s07_wb_dat_miso
    );

end architecture rtl;
