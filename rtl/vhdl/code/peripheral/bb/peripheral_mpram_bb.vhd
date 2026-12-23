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

-- Copyright (c) 2015-2025 by the author(s)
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
  use ieee.math_real.all;
  use work.vhdl_pkg.all;
  use work.peripheral_bb_pkg.all;

-- 16-bit BackBone Bus Multi-Port RAM

entity peripheral_mpram_bb is                                   -- Map BackBone transactions onto a separate memory port for each core.
  generic (
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR;  -- Peripheral base byte address
    MEM_SIZE  : integer                       := 256;           -- Memory size in bytes
    AW        : integer                       := 7;             -- Word address width
    DW        : integer                       := BB_DATA_WIDTH; -- Data bus width (16-bit)
    -- Number of independent memory ports.
    CORES_PER_TILE : integer := 8
  );
  port (
    -- Peripheral data output
    per_dout : out   std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(BB_DATA_WIDTH - 1 downto 0);
    mclk     : in    std_logic; -- Main system clock
    -- Peripheral address (14-bit word address)
    per_addr : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(BB_ADDR_WIDTH - 1 downto 0);
    -- Peripheral data input
    per_din : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(BB_DATA_WIDTH - 1 downto 0);
    per_en  : in    std_logic_vector(CORES_PER_TILE - 1 downto 0); -- Peripheral enable (high active)
    -- Peripheral write enable (high active, byte strobes)
    per_we  : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(BB_WE_WIDTH - 1 downto 0);
    puc_rst : in    std_logic -- Main system reset (high active)
  );
end entity peripheral_mpram_bb;

architecture rtl of peripheral_mpram_bb is -- Decode requests and connect each core's RAM.

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------
  constant BASE_WORD : unsigned(BB_ADDR_WIDTH - 1 downto 0) := unsigned(BASE_ADDR(14 downto 1));
  constant MEM_WORDS : integer                              := MEM_SIZE / 2;

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------
  component peripheral_mpram_generic_bb
    generic (
      AW       : integer := 7;
      DW       : integer := BB_DATA_WIDTH;
      MEM_SIZE : integer := 256
    );
    port (
      clk     : in    std_logic;
      puc_rst : in    std_logic;
      -- High bits enable the corresponding byte lanes in the memory word.
      we    : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);
      din   : in    std_logic_vector(DW - 1 downto 0);
      waddr : in    std_logic_vector(AW - 1 downto 0);
      raddr : in    std_logic_vector(AW - 1 downto 0);
      dout  : out   std_logic_vector(DW - 1 downto 0)
    );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------
  -- Select the per-core memory window before decoding access strobes.
  signal reg_sel  : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal mem_addr : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(AW - 1 downto 0);
  signal reg_read : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal reg_we   : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(BB_WE_WIDTH - 1 downto 0);
  signal reg_rd   : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal mem_dout : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(DW - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------
  -- Replicate the bus decoding and storage for each attached core.

  gen_core_ports : for t in 0 to CORES_PER_TILE - 1 generate
    signal word_offset_t : unsigned(BB_ADDR_WIDTH - 1 downto 0);

  begin
    -- 1) Address decoder
    reg_sel(t)    <= '1' when (per_en(t) = '1'
                                and unsigned(per_addr(t)) >= BASE_WORD
                                and unsigned(per_addr(t)) < (BASE_WORD + to_unsigned(MEM_WORDS, BB_ADDR_WIDTH)))
                       else '0';
    word_offset_t <= unsigned(per_addr(t)) - BASE_WORD;
    mem_addr(t)   <= std_logic_vector(word_offset_t(AW - 1 downto 0));

    -- 2) Read / byte-lane write enables
    reg_read(t) <= '1' when (per_we(t) = "00") else '0';
    reg_we(t)   <= (reg_sel(t) and per_we(t)(1)) & (reg_sel(t) and per_we(t)(0));
    reg_rd(t)   <= reg_sel(t) and reg_read(t);

    -- 3) Generic 16-bit MPRAM storage
    u_memory : peripheral_mpram_generic_bb
      generic map (
        AW       => AW,
        DW       => DW,
        MEM_SIZE => MEM_SIZE
      )
      port map (
        clk     => mclk,
        puc_rst => puc_rst,
        we      => reg_we(t),
        din     => per_din(t),
        waddr   => mem_addr(t),
        raddr   => mem_addr(t),
        dout    => mem_dout(t)
      );

    -- 4) Data output generation (OR-bus compatible: 0x0000 when unselected or during write)
    per_dout(t) <= mem_dout(t) when (reg_rd(t) = '1') else (others => '0');
  end generate gen_core_ports;

end architecture rtl;
