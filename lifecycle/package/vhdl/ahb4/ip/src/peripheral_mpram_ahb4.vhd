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
--              AMBA4 AHB-Lite Bus Interface                                  --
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
  use work.peripheral_ahb4_pkg.all;

entity peripheral_mpram_ahb4 is -- Map AHB4 transactions onto a separate memory port for each core.
  generic (
    MEM_SIZE  : integer := 256; -- Memory in Bytes
    MEM_DEPTH : integer := 256; -- Memory depth
    -- Bus byte-address width in bits.
    PLEN : integer := 64;
    -- Memory data word width in bits.
    XLEN              : integer := 64;
    TECHNOLOGY        : string  := "GENERIC";
    REGISTERED_OUTPUT : string  := "NO";

    -- Number of independent memory ports.
    CORES_PER_TILE : integer := 8
  );
  port (
    -- Asynchronously releases a stalled response when asserted low.
    hreset_n : in    std_logic;
    -- Clock for AHB address, data and response phases.
    hclk : in    std_logic;

    -- AHB Slave Interfaces (receive data from AHB Masters)
    -- AHB Masters connect to these ports
    -- Select, address and transfer attributes are indexed by core.
    hsel   : in    std_logic_vector(CORES_PER_TILE - 1 downto 0);
    haddr  : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(PLEN - 1 downto 0);
    hwdata : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);
    -- Read data returned for each selected core.
    hrdata : out   std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);
    hwrite : in    std_logic_vector(CORES_PER_TILE - 1 downto 0);
    hsize  : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(2 downto 0);
    -- Burst metadata and progress tracked for the requested transfer.
    hburst    : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(2 downto 0);
    hprot     : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(3 downto 0);
    htrans    : in    std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(1 downto 0);
    hmastlock : in    std_logic_vector(CORES_PER_TILE - 1 downto 0);
    hreadyout : out   std_logic_vector(CORES_PER_TILE - 1 downto 0);
    hready    : in    std_logic_vector(CORES_PER_TILE - 1 downto 0);
    hresp     : out   std_logic_vector(CORES_PER_TILE - 1 downto 0)
  );
end entity peripheral_mpram_ahb4;

architecture rtl of peripheral_mpram_ahb4 is -- Decode requests and connect each core's RAM.

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_mpram_generic_ahb4
    generic (
      ABITS : integer := 10;
      DBITS : integer := 32
    );
    port (
      rst_ni : in    std_logic;
      clk_i  : in    std_logic;

      -- Write side
      waddr_i : in    std_logic_vector(ABITS - 1 downto 0);
      din_i   : in    std_logic_vector(DBITS - 1 downto 0);
      we_i    : in    std_logic;
      be_i    : in    std_logic_vector((DBITS + 7) / 8 - 1 downto 0);

      -- Read side
      raddr_i : in    std_logic_vector(ABITS - 1 downto 0);
      dout_o  : out   std_logic_vector(DBITS - 1 downto 0)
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
  -- Registered per-core write enable for the AHB data phase.
  signal we         : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal be         : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(BE_SIZE - 1 downto 0);
  signal waddr      : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(PLEN - 1 downto 0);
  signal contention : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal ready      : std_logic_vector(CORES_PER_TILE - 1 downto 0);

  signal mem_contention     : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal mem_contention_reg : std_logic_vector(CORES_PER_TILE - 1 downto 0);
  signal mem_dout           : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);
  signal din_dly            : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);
  signal dout               : std_logic_matrix_t(CORES_PER_TILE - 1 downto 0)(XLEN - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  function gen_be (
    hsize_s : std_logic_vector(2 downto 0);
    haddr_s : std_logic_vector(PLEN - 1 downto 0)
  ) return std_logic_vector is

    variable full_be        : std_logic_vector(127 downto 0);
    variable haddr_masked   : std_logic_vector(6 downto 0);
    variable address_offset : std_logic_vector(6 downto 0);

    variable gen_be_return : std_logic_vector(BE_SIZE - 1 downto 0);

  begin

    -- get number of active lanes for a 1024bit databus (max width) for this HSIZE
    case (hsize_s) is

      when HSIZE_B1024 =>

        full_be := X"FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF";

      when HSIZE_B512 =>

        full_be := X"0000000000000000FFFFFFFFFFFFFFFF";

      when HSIZE_B256 =>

        full_be := X"000000000000000000000000FFFFFFFF";

      when HSIZE_B128 =>

        full_be := X"0000000000000000000000000000FFFF";

      when HSIZE_DWORD =>

        full_be := X"000000000000000000000000000000FF";

      when HSIZE_WORD =>

        full_be := X"0000000000000000000000000000000F";

      when HSIZE_HWORD =>

        full_be := X"00000000000000000000000000000003";

      when others =>

        full_be := X"00000000000000000000000000000001";

    end case;

    -- What are the lesser bits in HADDR?
    case (XLEN) is

      when 1024 =>

        address_offset := "1111111";

      when 0512 =>

        address_offset := "0111111";

      when 0256 =>

        address_offset := "0011111";

      when 0128 =>

        address_offset := "0001111";

      when 0064 =>

        address_offset := "0000111";

      when 0032 =>

        address_offset := "0000011";

      when 0016 =>

        address_offset := "0000001";

      when others =>

        address_offset := "0000000";

    end case;

    -- generate masked address
    haddr_masked := haddr_s(6 downto 0) and address_offset;

    -- create byte-enable
    gen_be_return := std_logic_vector(unsigned(full_be(BE_SIZE - 1 downto 0)) sll to_integer(unsigned(haddr_masked)));
    return gen_be_return;

  end gen_be; -- gen_be

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Replicate the bus decoding and storage for each attached core.

  -- Provide configured storage and request selection for each core.

  gen_core_ports : for t in 0 to CORES_PER_TILE - 1 generate
    -- generate internal write signal
    -- This causes read/write contention, which is handled by memory
    -- Register the write enable for each accepted AHB address phase.
    p_write_enable : process (hclk)
    begin

      if (rising_edge(hclk)) then
        if (hready(t) = '1') then
          we(t) <= hsel(t) and hwrite(t) and to_stdlogic(htrans(t) /= HTRANS_BUSY) and to_stdlogic(htrans(t) /= HTRANS_IDLE);
        else
          we(t) <= '0';
        end if;
      end if;

    end process p_write_enable;

    -- decode Byte-Enables
    -- Decode and register byte strobes from the transfer size and address.
    p_write_strobes : process (hclk)
    begin

      if (rising_edge(hclk)) then
        if (hready(t) = '1') then
          be(t) <= gen_be(hsize(t), haddr(t));
        end if;
      end if;

    end process p_write_strobes;

    -- store write address
    -- Capture the address before the write data phase.
    p_write_address : process (hclk)
    begin

      if (rising_edge(hclk)) then
        if (hready(t) = '1') then
          waddr(t) <= haddr(t);
        end if;
      end if;

    end process p_write_address;

    -- Is there read/write contention on the memory?
    contention(t) <= to_stdlogic(waddr(t)(MEM_ABITS + MEM_ABITS_LSB - 1 downto MEM_ABITS_LSB) = haddr(t)(MEM_ABITS + MEM_ABITS_LSB - 1 downto MEM_ABITS_LSB)) and we(t) and hsel(t) and hready(t) and not hwrite(t) and to_stdlogic(htrans(t) /= HTRANS_BUSY) and to_stdlogic(htrans(t) /= HTRANS_IDLE);

    -- if all bytes were written contention is/can be handled by memory
    -- otherwise stall a cycle (forced by N3S)
    -- We could do an exception for N3S here, but this file should be technology agnostic
    ready(t) <= not (contention(t) and reduce_nand(be(t)));

    -- Hookup Memory Wrapper
    -- Use two-port memory, due to pipelined AHB bus;
    --   the actual write to memory is 1 cycle late, causing read/write overlap
    -- This assumes there are input registers on the memory
    u_memory : peripheral_mpram_generic_ahb4
      generic map (
        ABITS => MEM_ABITS,
        DBITS => XLEN
      )
      port map (
        rst_ni => hreset_n,
        clk_i  => hclk,

        waddr_i => waddr(t)(MEM_ABITS + MEM_ABITS_LSB - 1 downto MEM_ABITS_LSB),
        din_i   => hwdata(t),
        we_i    => we(t),
        be_i    => be(t),

        raddr_i => haddr(t)(MEM_ABITS + MEM_ABITS_LSB - 1 downto MEM_ABITS_LSB),
        dout_o  => mem_dout(t)
      );

    -- Write-first bypass logic (integrated from 1r1w wrapper)
    mem_contention(t) <= we(t) and to_stdlogic(haddr(t)(MEM_ABITS + MEM_ABITS_LSB - 1 downto MEM_ABITS_LSB) = waddr(t)(MEM_ABITS + MEM_ABITS_LSB - 1 downto MEM_ABITS_LSB)) and reduce_and(be(t));

    -- Delay the data and contention flag for write-forwarding.
    p_write_bypass : process (hclk)
    begin

      if (rising_edge(hclk)) then
        mem_contention_reg(t) <= mem_contention(t);
        din_dly(t)            <= hwdata(t);
      end if;

    end process p_write_bypass;

    dout(t) <= din_dly(t) when (mem_contention_reg(t) = '1') else mem_dout(t);

    -- AHB bus response
    hresp(t) <= HRESP_OKAY; -- always OK

    -- Select registered output or the direct read-data path.

    gen_output_mode : if gen_direct_output : (REGISTERED_OUTPUT = "NO") generate
      -- Drive ready from the contention check or asynchronously release stalls during reset.
      p_ready_response : process (hclk, hreset_n)
      begin

        if (hreset_n = '0') then
          hreadyout(t) <= '1';
        elsif (rising_edge(hclk)) then
          hreadyout(t) <= ready(t);
        end if;

      end process p_ready_response;

      hrdata(t) <= dout(t);
    else gen_registered_output : generate
      -- Insert a cycle for nonsequential reads in the registered output mode.
      p_read_wait : process (hclk, hreset_n)
      begin

        if (hreset_n = '0') then
          hreadyout(t) <= '1';
        elsif (rising_edge(hclk)) then
          if (htrans(t) = HTRANS_NONSEQ and hwrite(t) = '0') then
            hreadyout(t) <= '0';
          else
            hreadyout(t) <= '1';
          end if;
        end if;

      end process p_read_wait;

      -- Capture read data when the preceding AHB transfer can advance.
      p_read_output : process (hclk)
      begin

        if (rising_edge(hclk)) then
          if (hready(t) = '1') then
            hrdata(t) <= dout(t);
          end if;
        end if;

      end process p_read_output;

    end generate gen_output_mode;

  end generate gen_core_ports;

end architecture rtl;
