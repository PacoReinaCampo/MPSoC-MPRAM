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
--              Types BFM Model Package & Reference                           --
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
  use work.peripheral_wb_pkg.all;

-- Declare the Wishbone reference component and its transaction vectors.
package peripheral_types_model_pkg is

  component peripheral_types_model is
    generic (
      -- Number of addressable memory words.
      MEM_DEPTH : positive := 64
    );
    port (
      -- Wishbone clock and reset for the transfer interface.
      wb_clk_i : in    std_logic;
      wb_rst_i : in    std_logic;

      -- Address, write payload, lane selection and cycle controls.
      wb_adr_i : in    std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
      wb_dat_i : in    std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      wb_sel_i : in    std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
      wb_we_i  : in    std_logic;
      wb_cyc_i : in    std_logic;
      wb_stb_i : in    std_logic;
      wb_cti_i : in    std_logic_vector(2 downto 0);
      wb_bte_i : in    std_logic_vector(1 downto 0);

      -- Read data and cycle termination outputs.
      wb_dat_o : out   std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
      wb_ack_o : out   std_logic;
      wb_err_o : out   std_logic;
      wb_rty_o : out   std_logic
    );
  end component peripheral_types_model;

  -- Record the Wishbone stimulus and expected response for one test case.

  type bus_tx_t is record
    -- Transfer direction, request fields and expected result.
    is_write : boolean;
    addr     : std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
    sel      : std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
    cti      : std_logic_vector(2 downto 0);
    bte      : std_logic_vector(1 downto 0);
    wdata    : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    exp_data : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    exp_err  : std_logic;
  end record;

  -- Keep directed transactions in execution order.

  type bus_cases_t is array (natural range <>) of bus_tx_t;

  -- Cases 0 to 5 cover Classic full/partial writes and reads
  -- Cases 6 to 8 cover Constant-address burst write + classic readback
  -- Cases 9 to 14 cover Linear incrementing burst write/read (3 beats each)
  -- Cases 15 to 22 cover Wrap-4 incrementing burst write/read (4 beats each)
  -- Case 23 covers Out-of-range error check
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 23) := ((true, x"00000004", "1111", CTI_CLASSIC, BTE_LINEAR, x"12345678", x"00000000", '0'), (true, x"00000008", "1111", CTI_CLASSIC, BTE_LINEAR, x"96A55A69", x"00000000", '0'), (false, x"00000004", "1111", CTI_CLASSIC, BTE_LINEAR, x"00000000", x"12345678", '0'), (true, x"00000004", "0101", CTI_CLASSIC, BTE_LINEAR, x"00AA00BB", x"00000000", '0'), (false, x"00000004", "1111", CTI_CLASSIC, BTE_LINEAR, x"00000000", x"12AA56BB", '0'), (false, x"00000008", "1111", CTI_CLASSIC, BTE_LINEAR, x"00000000", x"96A55A69", '0'), (true, x"0000000C", "1111", CTI_CONST_BURST, BTE_LINEAR, x"11112222", x"00000000", '0'), (true, x"0000000C", "1111", CTI_END_OF_BURST, BTE_LINEAR, x"33334444", x"00000000", '0'), (false, x"0000000C", "1111", CTI_CLASSIC, BTE_LINEAR, x"00000000", x"33334444", '0'), (true, x"00000010", "1111", CTI_INC_BURST, BTE_LINEAR, x"A0A00001", x"00000000", '0'), (true, x"00000014", "1111", CTI_INC_BURST, BTE_LINEAR, x"A0A00002", x"00000000", '0'), (true, x"00000018", "1111", CTI_END_OF_BURST, BTE_LINEAR, x"A0A00003", x"00000000", '0'), (false, x"00000010", "1111", CTI_INC_BURST, BTE_LINEAR, x"00000000", x"A0A00001", '0'), (false, x"00000014", "1111", CTI_INC_BURST, BTE_LINEAR, x"00000000", x"A0A00002", '0'), (false, x"00000018", "1111", CTI_END_OF_BURST, BTE_LINEAR, x"00000000", x"A0A00003", '0'), (true, x"00000028", "1111", CTI_INC_BURST, BTE_WRAP_4, x"B0B00002", x"00000000", '0'), (true, x"0000002C", "1111", CTI_INC_BURST, BTE_WRAP_4, x"B0B00003", x"00000000", '0'), (true, x"00000020", "1111", CTI_INC_BURST, BTE_WRAP_4, x"B0B00000", x"00000000", '0'), (true, x"00000024", "1111", CTI_END_OF_BURST, BTE_WRAP_4, x"B0B00001", x"00000000", '0'), (false, x"00000028", "1111", CTI_INC_BURST, BTE_WRAP_4, x"00000000", x"B0B00002", '0'), (false, x"0000002C", "1111", CTI_INC_BURST, BTE_WRAP_4, x"00000000", x"B0B00003", '0'), (false, x"00000020", "1111", CTI_INC_BURST, BTE_WRAP_4, x"00000000", x"B0B00000", '0'), (false, x"00000024", "1111", CTI_END_OF_BURST, BTE_WRAP_4, x"00000000", x"B0B00001", '0'), (false, x"00000400", "1111", CTI_CLASSIC, BTE_LINEAR, x"00000000", x"00000000", '1'));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_wb_pkg.all;

-- Provide expected Wishbone responses for comparison with the design.

entity peripheral_types_model is
  generic (
    -- Number of addressable memory words.
    MEM_DEPTH : positive := 64
  );
  port (
    -- Wishbone clock and reset for the transfer interface.
    wb_clk_i : in    std_logic;
    wb_rst_i : in    std_logic;

    -- Address, write payload, lane selection and cycle controls.
    wb_adr_i : in    std_logic_vector(WB_ADDR_WIDTH - 1 downto 0);
    wb_dat_i : in    std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_sel_i : in    std_logic_vector(WB_SEL_WIDTH - 1 downto 0);
    wb_we_i  : in    std_logic;
    wb_cyc_i : in    std_logic;
    wb_stb_i : in    std_logic;
    wb_cti_i : in    std_logic_vector(2 downto 0);
    wb_bte_i : in    std_logic_vector(1 downto 0);

    -- Read data and cycle termination outputs.
    wb_dat_o : out   std_logic_vector(WB_DATA_WIDTH - 1 downto 0);
    wb_ack_o : out   std_logic;
    wb_err_o : out   std_logic;
    wb_rty_o : out   std_logic
  );
end entity peripheral_types_model;

-- Model the memory contents and Wishbone response timing.

architecture behavioral of peripheral_types_model is

  -- A data word for each addressable memory index.

  type mem_t is array (0 to MEM_DEPTH - 1) of std_logic_vector(WB_DATA_WIDTH - 1 downto 0);

  -- Word storage and registered bus response state.
  signal memory  : mem_t                                        := (others => (others => '0'));
  signal dat_o_q : std_logic_vector(WB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal ack_o_q : std_logic                                    := '0';
  signal err_o_q : std_logic                                    := '0';

begin

  wb_dat_o <= dat_o_q;
  wb_ack_o <= ack_o_q;
  wb_err_o <= err_o_q;
  wb_rty_o <= '0';

  -- Process bus requests on clock edges and clear response state on reset.
  p_bus_access : process (wb_clk_i, wb_rst_i)

    -- Decode the word index and prepare data for the current access.
    variable idx      : integer range 0 to MEM_DEPTH - 1;
    variable addr_oob : boolean;
    variable word_v   : std_logic_vector(WB_DATA_WIDTH - 1 downto 0);

  begin

    if wb_rst_i = '1' then
      memory  <= (others => (others => '0'));
      dat_o_q <= (others => '0');
      ack_o_q <= '0';
      err_o_q <= '0';
    elsif rising_edge(wb_clk_i) then
      ack_o_q <= '0';
      err_o_q <= '0';
      if wb_cyc_i = '1' and wb_stb_i = '1' and ack_o_q = '0' and err_o_q = '0' then
        addr_oob := (wb_adr_i(WB_ADDR_WIDTH - 1 downto 8) /= x"000000");
        idx      := to_integer(unsigned(wb_adr_i(7 downto 2)));
        if addr_oob then
          err_o_q <= '1';
          dat_o_q <= (others => '0');
        else
          ack_o_q <= '1';
          if wb_we_i = '1' then
            word_v := memory(idx);

            for b in 0 to WB_SEL_WIDTH - 1 loop

              if wb_sel_i(b) = '1' then
                word_v(8 * b + 7 downto 8 * b) := wb_dat_i(8 * b + 7 downto 8 * b);
              end if;

            end loop;

            memory(idx) <= word_v;
          else
            dat_o_q <= memory(idx);
          end if;
        end if;
      end if;
    end if;

  end process p_bus_access;

end architecture behavioral;
