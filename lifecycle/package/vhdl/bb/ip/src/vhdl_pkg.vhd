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

-- Copyright (c) 2017-2018 by the author(s)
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

package vhdl_pkg is -- Share unconstrained logic arrays and vector reduction functions.

  ------------------------------------------------------------------------------
  -- Types
  ------------------------------------------------------------------------------

  -- Index words of independently constrained logic vectors.

  type std_logic_matrix_t is array (natural range <>) of std_logic_vector;

  -- One index selects a nested logic array with 2 remaining dimensions.

  type std_logic_3d_array_t is array (natural range <>) of std_logic_matrix_t;

  -- One index selects a nested logic array with 3 remaining dimensions.

  type std_logic_4d_array_t is array (natural range <>) of std_logic_3d_array_t;

  -- One index selects a nested logic array with 4 remaining dimensions.

  type std_logic_5d_array_t is array (natural range <>) of std_logic_4d_array_t;

  -- One index selects a nested logic array with 5 remaining dimensions.

  type std_logic_6d_array_t is array (natural range <>) of std_logic_5d_array_t;

  -- One index selects a nested logic array with 6 remaining dimensions.

  type std_logic_7d_array_t is array (natural range <>) of std_logic_6d_array_t;

  -- One index selects a nested logic array with 7 remaining dimensions.

  type std_logic_8d_array_t is array (natural range <>) of std_logic_7d_array_t;

  -- One index selects a nested logic array with 8 remaining dimensions.

  type std_logic_9d_array_t is array (natural range <>) of std_logic_8d_array_t;

  -- Two independent indices select a resolved logic scalar.

  type xy_std_logic_t is array (natural range <>, natural range <>) of std_logic;

  -- Two independent indices select an unconstrained logic vector.

  type xy_std_logic_vector_t is array (natural range <>, natural range <>) of std_logic_vector;

  -- Two independent indices select a matrix of logic vectors.

  type xy_std_logic_matrix_t is array (natural range <>, natural range <>) of std_logic_matrix_t;

  -- Two independent indices select a nested logic array with 2 remaining dimensions.

  type xy_std_logic_3d_array_t is array (natural range <>, natural range <>) of std_logic_3d_array_t;

  -- Two independent indices select a nested logic array with 3 remaining dimensions.

  type xy_std_logic_4d_array_t is array (natural range <>, natural range <>) of std_logic_4d_array_t;

  -- Two independent indices select a nested logic array with 4 remaining dimensions.

  type xy_std_logic_5d_array_t is array (natural range <>, natural range <>) of std_logic_5d_array_t;

  -- Two independent indices select a nested logic array with 5 remaining dimensions.

  type xy_std_logic_6d_array_t is array (natural range <>, natural range <>) of std_logic_6d_array_t;

  -- Two independent indices select a nested logic array with 6 remaining dimensions.

  type xy_std_logic_7d_array_t is array (natural range <>, natural range <>) of std_logic_7d_array_t;

  -- Two independent indices select a nested logic array with 7 remaining dimensions.

  type xy_std_logic_8d_array_t is array (natural range <>, natural range <>) of std_logic_8d_array_t;

  -- Two independent indices select a nested logic array with 8 remaining dimensions.

  type xy_std_logic_9d_array_t is array (natural range <>, natural range <>) of std_logic_9d_array_t;

  -- Three independent indices select a resolved logic scalar.

  type xyz_std_logic_t is array (natural range <>, natural range <>, natural range <>) of std_logic;

  -- Three independent indices select an unconstrained logic vector.

  type xyz_std_logic_vector_t is array (natural range <>, natural range <>, natural range <>) of std_logic_vector;

  -- Three independent indices select a matrix of logic vectors.

  type xyz_std_logic_matrix_t is array (natural range <>, natural range <>, natural range <>) of std_logic_matrix_t;

  -- Three independent indices select a nested logic array with 2 remaining dimensions.

  type xyz_std_logic_3d_array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_3d_array_t;

  -- Three independent indices select a nested logic array with 3 remaining dimensions.

  type xyz_std_logic_4d_array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_4d_array_t;

  -- Three independent indices select a nested logic array with 4 remaining dimensions.

  type xyz_std_logic_5d_array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_5d_array_t;

  -- Three independent indices select a nested logic array with 5 remaining dimensions.

  type xyz_std_logic_6d_array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_6d_array_t;

  -- Three independent indices select a nested logic array with 6 remaining dimensions.

  type xyz_std_logic_7d_array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_7d_array_t;

  -- Three independent indices select a nested logic array with 7 remaining dimensions.

  type xyz_std_logic_8d_array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_8d_array_t;

  -- Three independent indices select a nested logic array with 8 remaining dimensions.

  type xyz_std_logic_9d_array_t is array (natural range <>, natural range <>, natural range <>) of std_logic_9d_array_t;

  -- Convert a Boolean predicate to a resolved logic level.

  function to_stdlogic (input          : boolean) return std_logic;

  -- Reduce all bits with AND, starting with the logic-one identity.

  function reduce_and (reduce_and_in   : std_logic_vector) return std_logic;

  -- Return the complement of the vector's AND reduction.

  function reduce_nand (reduce_nand_in : std_logic_vector) return std_logic;

  -- Return the complement of the vector's OR reduction.

  function reduce_nor (reduce_nor_in   : std_logic_vector) return std_logic;

  -- Reduce all bits with OR, starting with the logic-zero identity.

  function reduce_or (reduce_or_in     : std_logic_vector) return std_logic;

  -- Return the vector's parity through XOR reduction.

  function reduce_xor (reduce_xor_in   : std_logic_vector) return std_logic;

end package vhdl_pkg;

package body vhdl_pkg is -- Implement Boolean conversion and vector reductions.

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  function to_stdlogic ( -- Convert a Boolean predicate to a resolved logic level.
    input : boolean -- Boolean input to convert to a resolved logic value.
  ) return std_logic is
  begin

    if input then
      return('1');
    else
      return('0');
    end if;

  end function to_stdlogic;

  function reduce_and ( -- Reduce all bits with AND, starting with the logic-one identity.
    reduce_and_in : std_logic_vector -- Vector to reduce with AND.
  ) return std_logic is

    variable reduce_and_out : std_logic := '1'; -- Progressively combine the input bits, with one as the starting value.

  begin

    for bit_index in reduce_and_in'range loop

      reduce_and_out := reduce_and_out and reduce_and_in(bit_index);

    end loop;

    return reduce_and_out;

  end reduce_and;

  function reduce_nand ( -- Return the complement of the vector's AND reduction.
    reduce_nand_in : std_logic_vector -- Vector to reduce then invert.
  ) return std_logic is
  begin

    return not reduce_and(reduce_nand_in);

  end reduce_nand;

  function reduce_nor ( -- Return the complement of the vector's OR reduction.
    reduce_nor_in : std_logic_vector -- Vector to reduce with OR and then invert.
  ) return std_logic is
  begin

    return not reduce_or(reduce_nor_in);

  end reduce_nor;

  function reduce_or ( -- Reduce all bits with OR, starting with the logic-zero identity.
    reduce_or_in : std_logic_vector -- Vector to test for any asserted bit.
  ) return std_logic is

    variable reduce_or_out : std_logic := '0'; -- Progressively combine the input bits, with zero as the starting value.

  begin

    for bit_index in reduce_or_in'range loop

      reduce_or_out := reduce_or_out or reduce_or_in(bit_index);

    end loop;

    return reduce_or_out;

  end reduce_or;

  function reduce_xor ( -- Return the vector's parity through XOR reduction.
    reduce_xor_in : std_logic_vector -- Vector contributing to the parity result.
  ) return std_logic is

    variable reduce_xor_out : std_logic := '0'; -- Accumulate parity from an initially even value.

  begin

    for bit_index in reduce_xor_in'range loop

      reduce_xor_out := reduce_xor_out xor reduce_xor_in(bit_index);

    end loop;

    return reduce_xor_out;

  end reduce_xor;

end package body vhdl_pkg;
