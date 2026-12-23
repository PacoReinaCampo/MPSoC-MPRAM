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
--              Multi Port SRAM                                               --
--              AMBA4 APB Bus Interface                                       --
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
  use work.vhdl_pkg.all;
  use work.peripheral_apb4_pkg.all;

entity peripheral_mpram_apb4 is -- Map APB4 transactions onto a separate memory port for each core.
  generic (
    MEM_SIZE  : integer := 256; -- Memory in Bytes
    MEM_DEPTH : integer := 256; -- Memory depth
    -- Bus byte-address width in bits.
    PLEN : integer := PADDR_SIZE;
    -- Memory data word width in bits.
    XLEN : integer := PDATA_SIZE;
    -- Number of independent memory ports.
    CORES_PER_TILE : integer := 8
  );
  port (
    -- Active-low asynchronous reset for registered read data.
    preset_n : in    std_logic;
    -- Clock for APB SETUP and ACCESS phases.
    pclk : in    std_logic;

    -- APB4 Slave Interfaces
    -- Select and request signals for the independent APB ports.
    psel    : in    std_logic_vector(CORES_PER_TILE - 1 downto 0);
    penable : in    std_logic_vector(CORES_PER_TILE - 1 downto 0);
    paddr   : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(PLEN - 1 downto 0);
    pwrite  : in    std_logic_vector(CORES_PER_TILE - 1 downto 0);
    pwdata  : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);
    pstrb   : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)((XLEN + 7) / 8 - 1 downto 0);
    -- Read data and completion signals returned to each core.
    prdata  : out   std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);
    pready  : out   std_logic_vector(CORES_PER_TILE - 1 downto 0);
    pslverr : out   std_logic_vector(CORES_PER_TILE - 1 downto 0)
  );
end entity peripheral_mpram_apb4;

architecture rtl of peripheral_mpram_apb4 is -- Decode requests and connect each core's RAM.

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_mpram_generic_apb4
    generic (
      ABITS : integer := 10;
      DBITS : integer := 32
    );
    port (
      rst_ni : in    std_logic;
      clk_i  : in    std_logic;

      req_i : in    std_logic;
      we_i  : in    std_logic;
      be_i  : in    std_logic_vector((DBITS + 7) / 8 - 1 downto 0);

      addr_i : in    std_logic_vector(ABITS - 1 downto 0);
      din_i  : in    std_logic_vector(DBITS - 1 downto 0);
      dout_o : out   std_logic_vector(DBITS - 1 downto 0)
    );
  end component;

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------
  -- Number of byte-enable lanes per memory word.
  constant BE_SIZE : integer := (XLEN + 7) / 8;

  -- Convert the configured byte capacity to addressable words.
  constant MEM_SIZE_DEPTH : integer := 8 * MEM_SIZE / XLEN;
  constant REAL_MEM_DEPTH : integer := maximum(MEM_DEPTH, MEM_SIZE_DEPTH);

  -- Word-address width used at the memory port.
  constant MEM_ABITS     : integer := integer(ceil(log2(real(REAL_MEM_DEPTH))));
  constant MEM_ABITS_LSB : integer := integer(ceil(log2(real(BE_SIZE))));

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  -- Qualify the operation presented to the underlying memory port.
  signal req_int : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal we_int  : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal be_int  : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(BE_SIZE - 1 downto 0);
  signal dout    : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Replicate the bus decoding and storage for each attached core.

  -- Provide configured storage and request selection for each core.

  gen_core_ports : for t in 0 to CORES_PER_TILE - 1 generate
    -- Read on SETUP phase so data is ready on ACCESS phase (0 wait states);
    -- Write commits at the end of ACCESS phase.
    req_int(t) <= psel(t) and ((pwrite(t) and penable(t)) or (not pwrite(t) and not penable(t)));
    we_int(t)  <= psel(t) and penable(t) and pwrite(t);
    be_int(t)  <= pstrb(t);

    u_memory : peripheral_mpram_generic_apb4 -- Connect this core's decoded request and byte strobes to its RAM.
      generic map (
        ABITS => MEM_ABITS,
        DBITS => XLEN
      )
      port map (
        rst_ni => preset_n,
        clk_i  => pclk,

        req_i  => req_int(t),
        we_i   => we_int(t),
        be_i   => be_int(t),
        addr_i => paddr(t)(MEM_ABITS + MEM_ABITS_LSB - 1 downto MEM_ABITS_LSB),
        din_i  => pwdata(t),
        dout_o => dout(t)
      );

    -- APB4 bus response
    prdata(t)  <= dout(t);
    pready(t)  <= '1';
    pslverr(t) <= '0';
  end generate gen_core_ports;

end architecture rtl;
