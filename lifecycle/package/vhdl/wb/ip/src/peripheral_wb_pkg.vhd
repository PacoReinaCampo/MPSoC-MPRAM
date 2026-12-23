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
--              Package                                                       --
--              Bus Functional Model                                          --
--              WishBone Bus Interface                                        --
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

package peripheral_wb_pkg is -- Define the Wishbone fields and encodings shared by the bus interfaces.

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Wishbone address, payload and byte select widths.
  constant WB_ADDR_WIDTH : integer := 32;
  constant WB_DATA_WIDTH : integer := 32;
  constant WB_SEL_WIDTH  : integer := WB_DATA_WIDTH / 8;

  -- Internal flags distinguish classic transfers from bursts.
  constant CLASSIC_CYCLE : std_logic := '0';
  constant BURST_CYCLE   : std_logic := '1';

  -- Direction flags distinguish reads from writes.
  constant READ    : std_logic := '0';
  constant WRITE   : std_logic := '1';
  constant READING : std_logic := '0';
  constant WRITING : std_logic := '1';

  -- Cycle type identifiers mark classic, burst and end beats.
  constant CTI_CLASSIC      : std_logic_vector(2 downto 0) := "000";
  constant CTI_CONST_BURST  : std_logic_vector(2 downto 0) := "001";
  constant CTI_INC_BURST    : std_logic_vector(2 downto 0) := "010";
  constant CTI_END_OF_BURST : std_logic_vector(2 downto 0) := "111";

  -- Burst type extensions select linear or bounded wrapping addresses.
  constant BTE_LINEAR  : std_logic_vector(1 downto 0) := "00";
  constant BTE_WRAP_4  : std_logic_vector(1 downto 0) := "01";
  constant BTE_WRAP_8  : std_logic_vector(1 downto 0) := "10";
  constant BTE_WRAP_16 : std_logic_vector(1 downto 0) := "11";

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  -- Map the cycle type field to classic or burst access.

  function get_cycle_type (            -- Map the cycle type field to classic or burst access.
    cti : std_logic_vector(2 downto 0) -- Cycle type field from the current Wishbone beat.
  ) return std_logic;

  -- Check whether the cycle type ends the current transfer.

  function wb_is_last (                -- Check whether the beat ends a transfer.
    cti : std_logic_vector(2 downto 0) -- Cycle type field from the current Wishbone beat.
  ) return std_logic;

  -- Advance the address for an incrementing burst and apply its wrap boundary.

  function wb_next_adr (                   -- Advance an incrementing burst address and apply the wrap boundary.
    adr_i : std_logic_vector(31 downto 0); -- Byte address of the current beat.
    cti_i : std_logic_vector(2 downto 0);  -- Cycle type selects whether the address advances.
    bte_i : std_logic_vector(1 downto 0);  -- Select linear crossing or a bounded wrap length.
    dw    : integer                        -- Data width in bits, used to convert word and byte addresses.
  ) return std_logic_vector;

end peripheral_wb_pkg;

package body peripheral_wb_pkg is

  function get_cycle_type ( -- Map the cycle type field to classic or burst access.
    cti : std_logic_vector(2 downto 0) -- Cycle type field from the current Wishbone beat.
  ) return std_logic is
  begin

    if (cti = CTI_CLASSIC) then
      return CLASSIC_CYCLE;
    else
      return BURST_CYCLE;
    end if;

  end get_cycle_type;

  function wb_is_last ( -- Check whether the beat ends a transfer.
    cti : std_logic_vector(2 downto 0) -- Cycle type field from the current Wishbone beat.
  ) return std_logic is
  begin

    case (cti) is

      when CTI_CLASSIC =>

        return '1';

      when CTI_CONST_BURST =>

        return '0';

      when CTI_INC_BURST =>

        return '0';

      when CTI_END_OF_BURST =>

        return '1';

      when others =>

        return '1';

    end case;

  end wb_is_last;

  function wb_next_adr ( -- Advance an incrementing burst address and apply the wrap boundary.
    adr_i : std_logic_vector(31 downto 0); -- Byte address of the current beat.
    cti_i : std_logic_vector(2 downto 0); -- Cycle type selects whether the address advances.
    bte_i : std_logic_vector(1 downto 0); -- Select linear crossing or a bounded wrap length.
    dw    : integer -- Data width in bits, used to convert word and byte addresses.
  ) return std_logic_vector is

    variable adr   : std_logic_vector(31 downto 0); -- Temporary word-index address before byte scaling.
    variable shift : integer; -- Byte-offset bit count for the selected data width.

  begin

    if (dw = 64) then
      shift := 3;
    elsif (dw = 32) then
      shift := 2;
    elsif (dw = 16) then
      shift := 1;
    else
      shift := 0;
    end if;

    adr := std_logic_vector(unsigned(adr_i) srl shift);

    if (cti_i = CTI_INC_BURST) then

      case (bte_i) is

        when BTE_LINEAR =>

          adr := std_logic_vector(unsigned(adr) + to_unsigned(1, 32));

        when BTE_WRAP_4 =>

          adr := adr(31 downto 2) & std_logic_vector(unsigned(adr(1 downto 0)) + to_unsigned(1, 2));

        when BTE_WRAP_8 =>

          adr := adr(31 downto 3) & std_logic_vector(unsigned(adr(2 downto 0)) + to_unsigned(1, 3));

        when BTE_WRAP_16 =>

          adr := adr(31 downto 4) & std_logic_vector(unsigned(adr(3 downto 0)) + to_unsigned(1, 4));

        when others =>

          null;

      end case;

    end if;

    return std_logic_vector(unsigned(adr) sll shift);

  end wb_next_adr;

end peripheral_wb_pkg;
