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
--              MPSoC-MPRAM Verification Template                             --
--              Osvvm BFM Testbench                                           --
--              WishBone B4 Bus Interface                                     --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2022-2025 by the author(s)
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
  use std.env.all;

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_wb_pkg.all;
  use work.peripheral_osvvm_design_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Check the Wishbone design and reference model with the same stimulus.

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

-- Drive a common bus clock and compare the two sets of responses.

architecture test of peripheral_osvvm_testbench is

  -- Clock, reset and shared stimulus for both Wishbone instances.
  signal wb_clk_i : std_logic                                    := '0';
  signal wb_rst_i : std_logic                                    := '1';
  signal wb_adr_i : std_logic_vector(WB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal wb_dat_i : std_logic_vector(WB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal wb_sel_i : std_logic_vector(WB_SEL_WIDTH - 1 downto 0)  := (others => '0');
  signal wb_we_i  : std_logic                                    := '0';
  signal wb_cyc_i : std_logic                                    := '0';
  signal wb_stb_i : std_logic                                    := '0';
  signal wb_cti_i : std_logic_vector(2 downto 0)                 := CTI_CLASSIC;
  signal wb_bte_i : std_logic_vector(1 downto 0)                 := BTE_LINEAR;

  -- Returned data and cycle termination status from both targets.
  signal wb_dat_o_dut : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
  signal wb_dat_o_ref : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
  signal wb_ack_o_dut : std_logic;
  signal wb_ack_o_ref : std_logic;
  signal wb_err_o_dut : std_logic;
  signal wb_err_o_ref : std_logic;
  signal wb_rty_o_dut : std_logic;
  signal wb_rty_o_ref : std_logic;

begin

  wb_clk_i <= not wb_clk_i after 5 ns;

  -- Connect the design to the common stimulus and its own response signals.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      wb_clk_i => wb_clk_i,
      wb_rst_i => wb_rst_i,
      wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i,
      wb_sel_i => wb_sel_i,
      wb_we_i  => wb_we_i,
      wb_cyc_i => wb_cyc_i,
      wb_stb_i => wb_stb_i,
      wb_cti_i => wb_cti_i,
      wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_dut,
      wb_ack_o => wb_ack_o_dut,
      wb_err_o => wb_err_o_dut,
      wb_rty_o => wb_rty_o_dut
    );

  -- Run the reference target in parallel on the same request signals.
  u_reference_model : entity work.peripheral_osvvm_model
    port map (
      wb_clk_i => wb_clk_i,
      wb_rst_i => wb_rst_i,
      wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i,
      wb_sel_i => wb_sel_i,
      wb_we_i  => wb_we_i,
      wb_cyc_i => wb_cyc_i,
      wb_stb_i => wb_stb_i,
      wb_cti_i => wb_cti_i,
      wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_ref,
      wb_ack_o => wb_ack_o_ref,
      wb_err_o => wb_err_o_ref,
      wb_rty_o => wb_rty_o_ref
    );

  -- Apply directed transactions and record which coverage bins they exercise.
  p_stimulus : process

    -- Count exercises of each directed coverage bin across the test.
    variable cov : bus_cov_bins_t := init_bus_cov;

    -- Initialize the request lines and release reset before the first transfer.

    procedure reset_bus is
    begin

      wb_rst_i <= '1';
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_we_i  <= '0';
      wb_cti_i <= CTI_CLASSIC;
      wb_bte_i <= BTE_LINEAR;
      wait until falling_edge(wb_clk_i);
      wait until falling_edge(wb_clk_i);
      wb_rst_i <= '0';
      wait until falling_edge(wb_clk_i);

    end procedure;

    -- Drive one Wishbone write through the transfer completion phase.

    procedure wb_write (
      -- Write address, payload and transfer controls.
      constant ADDR    : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant DATA    : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant SEL     : in std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
      constant EXP_ERR : in std_logic
    ) is
    begin

      wait until falling_edge(wb_clk_i);
      wb_adr_i <= ADDR;
      wb_dat_i <= DATA;
      wb_sel_i <= SEL;
      wb_we_i  <= WRITING;
      wb_cti_i <= CTI_CLASSIC;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);

      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop

        wait until rising_edge(wb_clk_i);

      end loop;

      assert wb_ack_o_dut = (not EXP_ERR) and wb_ack_o_ref = (not EXP_ERR) and
             wb_err_o_dut = EXP_ERR and wb_err_o_ref = EXP_ERR
        report "WB write resp mismatch" severity failure;
      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_we_i  <= READING;

    end procedure;

    -- Issue one Wishbone read and check the returned data or status.

    procedure wb_read (
      -- Read address and expected result for this transfer.
      constant ADDR     : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant EXP_DATA : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant EXP_ERR  : in std_logic
    ) is
    begin

      wait until falling_edge(wb_clk_i);
      wb_adr_i <= ADDR;
      wb_dat_i <= (others => '0');
      wb_sel_i <= "1111";
      wb_we_i  <= READING;
      wb_cti_i <= CTI_CLASSIC;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);

      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop

        wait until rising_edge(wb_clk_i);

      end loop;

      assert wb_ack_o_dut = (not EXP_ERR) and wb_ack_o_ref = (not EXP_ERR) and
             wb_err_o_dut = EXP_ERR and wb_err_o_ref = EXP_ERR
        report "WB read resp mismatch" severity failure;

      if EXP_ERR = '0' then
        assert wb_dat_o_dut = EXP_DATA and wb_dat_o_ref = EXP_DATA
          report "WB read data mismatch" severity failure;
      end if;

      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';

    end procedure;

    -- Check the three read beats of an incrementing Wishbone burst.

    procedure wb_burst_read_3 (
      -- Starting address and the expected value of each read beat.
      constant BASE_ADDR : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant EXP0      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant EXP1      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant EXP2      : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0)
    ) is

      -- Three expected data beats in burst order.

      type exp_arr_t is array (0 to 2) of std_logic_vector(WB_DATA_WIDTH - 1 downto 0);

      -- Expected read data indexed by beat number.
      variable exp_a : exp_arr_t := (EXP0, EXP1, EXP2);

    begin

      for b in 0 to 2 loop

        wait until falling_edge(wb_clk_i);
        wb_adr_i <= std_logic_vector(unsigned(BASE_ADDR) + to_unsigned(4 * b, WB_ADDR_WIDTH));
        wb_sel_i <= "1111";
        wb_we_i  <= READING;

        if b = 2 then wb_cti_i <= CTI_END_OF_BURST; else wb_cti_i <= CTI_INC_BURST; end if;

        wb_cyc_i <= '1';
        wb_stb_i <= '1';
        wait until rising_edge(wb_clk_i);

        while wb_ack_o_dut = '0' loop

          wait until rising_edge(wb_clk_i);

        end loop;

        assert wb_dat_o_dut = exp_a(b) and wb_dat_o_ref = exp_a(b) and wb_ack_o_ref = '1'
          report "WB burst read mismatch" severity failure;

      end loop;

      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_cti_i <= CTI_CLASSIC;

    end procedure;

    -- Drive one beat within the active Wishbone cycle.

    procedure wb_burst_beat (
      -- Beat address, data, lane enables and burst control fields.
      constant ADDR     : in std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      constant WDATA    : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant EXP_DATA : in std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      constant SEL      : in std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
      constant WE       : in std_logic;
      constant CTI      : in std_logic_vector(2 downto 0);
      constant BTE      : in std_logic_vector(1 downto 0)
    ) is
    begin

      wait until falling_edge(wb_clk_i);
      wb_adr_i <= ADDR;
      wb_dat_i <= WDATA;
      wb_sel_i <= SEL;
      wb_we_i  <= WE;
      wb_cti_i <= CTI;
      wb_bte_i <= BTE;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);

      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop

        wait until rising_edge(wb_clk_i);

      end loop;

      assert wb_ack_o_dut = '1' and wb_ack_o_ref = '1' and wb_err_o_dut = '0' and wb_err_o_ref = '0'
        report "WB burst resp mismatch" severity failure;

      if WE = READING then
        assert wb_dat_o_dut = EXP_DATA and wb_dat_o_ref = EXP_DATA
          report "WB burst read mismatch" severity failure;
      end if;

    end procedure;

    -- Release the Wishbone cycle after its final beat.

    procedure wb_burst_end is
    begin

      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wb_we_i  <= READING;
      wb_cti_i <= CTI_CLASSIC;
      wb_bte_i <= BTE_LINEAR;

    end procedure;

  begin

    reset_bus;
    -- Classic full/partial write and readback
    wb_write(x"00000004", x"12345678", "1111", '0');
    mark_bus_bin(cov, COV_BIN_FULL_WRITE);
    wb_write(x"00000004", x"00AA00BB", "0101", '0');
    mark_bus_bin(cov, COV_BIN_PART_WRITE);
    wb_read (x"00000004", x"12AA56BB", '0');
    mark_bus_bin(cov, COV_BIN_READBACK);
    -- Constant-address burst (CTI_CONST_BURST -> CTI_END_OF_BURST)
    wb_burst_beat(x"0000000C", x"11112222", x"00000000", "1111", WRITING, CTI_CONST_BURST,  BTE_LINEAR);
    wb_burst_beat(x"0000000C", x"33334444", x"00000000", "1111", WRITING, CTI_END_OF_BURST, BTE_LINEAR);
    wb_burst_end;
    wb_read(x"0000000C", x"33334444", '0');
    mark_bus_bin(cov, COV_BIN_CONST_BURST);
    -- Linear incrementing burst write/read (CTI_INC_BURST + BTE_LINEAR)
    wb_burst_beat(x"00000010", x"A0A00001", x"00000000", "1111", WRITING, CTI_INC_BURST,    BTE_LINEAR);
    wb_burst_beat(x"00000014", x"A0A00002", x"00000000", "1111", WRITING, CTI_INC_BURST,    BTE_LINEAR);
    wb_burst_beat(x"00000018", x"A0A00003", x"00000000", "1111", WRITING, CTI_END_OF_BURST, BTE_LINEAR);
    wb_burst_end;
    wb_burst_read_3(x"00000010", x"A0A00001", x"A0A00002", x"A0A00003");
    mark_bus_bin(cov, COV_BIN_INC_BURST);
    -- Wrap-4 incrementing burst write/read (CTI_INC_BURST + BTE_WRAP_4)
    wb_burst_beat(x"00000028", x"B0B00002", x"00000000", "1111", WRITING, CTI_INC_BURST,    BTE_WRAP_4);
    wb_burst_beat(x"0000002C", x"B0B00003", x"00000000", "1111", WRITING, CTI_INC_BURST,    BTE_WRAP_4);
    wb_burst_beat(x"00000020", x"B0B00000", x"00000000", "1111", WRITING, CTI_INC_BURST,    BTE_WRAP_4);
    wb_burst_beat(x"00000024", x"B0B00001", x"00000000", "1111", WRITING, CTI_END_OF_BURST, BTE_WRAP_4);
    wb_burst_end;
    wb_burst_beat(x"00000028", x"00000000", x"B0B00002", "1111", READING, CTI_INC_BURST,    BTE_WRAP_4);
    wb_burst_beat(x"0000002C", x"00000000", x"B0B00003", "1111", READING, CTI_INC_BURST,    BTE_WRAP_4);
    wb_burst_beat(x"00000020", x"00000000", x"B0B00000", "1111", READING, CTI_INC_BURST,    BTE_WRAP_4);
    wb_burst_beat(x"00000024", x"00000000", x"B0B00001", "1111", READING, CTI_END_OF_BURST, BTE_WRAP_4);
    wb_burst_end;
    mark_bus_bin(cov, COV_BIN_WRAP4_BURST);
    -- Out-of-range error check
    wb_read (x"00000400", x"00000000", '1');
    mark_bus_bin(cov, COV_BIN_CORNER);
    assert all_bus_bins_covered(cov)
      report "OSVVM WB coverage incomplete" severity failure;
    report "Peripheral osvvm WB template PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
