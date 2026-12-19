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
--              TileLink Bus Interface                                        --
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

entity peripheral_mpram_tl_vhdl is
  port (
    -- Common and peripheral signals
    rst                       : in  std_logic;
    clk                       : in  std_logic;

    -- BIU slave interface 0
    s00_biu_stb               : in  std_logic;
    s00_biu_stb_ack           : out std_logic;
    s00_biu_d_ack             : out std_logic;
    s00_biu_d                 : in  std_logic_vector(63 downto 0);
    s00_biu_adri              : in  std_logic_vector(63 downto 0);
    s00_biu_adro              : out std_logic_vector(63 downto 0);
    s00_biu_size              : in  std_logic_vector(2 downto 0);
    s00_biu_type              : in  std_logic_vector(2 downto 0);
    s00_biu_prot              : in  std_logic_vector(2 downto 0);
    s00_biu_lock              : in  std_logic;
    s00_biu_we                : in  std_logic;
    s00_biu_q                 : out std_logic_vector(63 downto 0);
    s00_biu_ack               : out std_logic;
    s00_biu_err               : out std_logic;

    -- BIU slave interface 1
    s01_biu_stb               : in  std_logic;
    s01_biu_stb_ack           : out std_logic;
    s01_biu_d_ack             : out std_logic;
    s01_biu_d                 : in  std_logic_vector(63 downto 0);
    s01_biu_adri              : in  std_logic_vector(63 downto 0);
    s01_biu_adro              : out std_logic_vector(63 downto 0);
    s01_biu_size              : in  std_logic_vector(2 downto 0);
    s01_biu_type              : in  std_logic_vector(2 downto 0);
    s01_biu_prot              : in  std_logic_vector(2 downto 0);
    s01_biu_lock              : in  std_logic;
    s01_biu_we                : in  std_logic;
    s01_biu_q                 : out std_logic_vector(63 downto 0);
    s01_biu_ack               : out std_logic;
    s01_biu_err               : out std_logic;

    -- BIU slave interface 2
    s02_biu_stb               : in  std_logic;
    s02_biu_stb_ack           : out std_logic;
    s02_biu_d_ack             : out std_logic;
    s02_biu_d                 : in  std_logic_vector(63 downto 0);
    s02_biu_adri              : in  std_logic_vector(63 downto 0);
    s02_biu_adro              : out std_logic_vector(63 downto 0);
    s02_biu_size              : in  std_logic_vector(2 downto 0);
    s02_biu_type              : in  std_logic_vector(2 downto 0);
    s02_biu_prot              : in  std_logic_vector(2 downto 0);
    s02_biu_lock              : in  std_logic;
    s02_biu_we                : in  std_logic;
    s02_biu_q                 : out std_logic_vector(63 downto 0);
    s02_biu_ack               : out std_logic;
    s02_biu_err               : out std_logic;

    -- BIU slave interface 3
    s03_biu_stb               : in  std_logic;
    s03_biu_stb_ack           : out std_logic;
    s03_biu_d_ack             : out std_logic;
    s03_biu_d                 : in  std_logic_vector(63 downto 0);
    s03_biu_adri              : in  std_logic_vector(63 downto 0);
    s03_biu_adro              : out std_logic_vector(63 downto 0);
    s03_biu_size              : in  std_logic_vector(2 downto 0);
    s03_biu_type              : in  std_logic_vector(2 downto 0);
    s03_biu_prot              : in  std_logic_vector(2 downto 0);
    s03_biu_lock              : in  std_logic;
    s03_biu_we                : in  std_logic;
    s03_biu_q                 : out std_logic_vector(63 downto 0);
    s03_biu_ack               : out std_logic;
    s03_biu_err               : out std_logic;

    -- BIU slave interface 4
    s04_biu_stb               : in  std_logic;
    s04_biu_stb_ack           : out std_logic;
    s04_biu_d_ack             : out std_logic;
    s04_biu_d                 : in  std_logic_vector(63 downto 0);
    s04_biu_adri              : in  std_logic_vector(63 downto 0);
    s04_biu_adro              : out std_logic_vector(63 downto 0);
    s04_biu_size              : in  std_logic_vector(2 downto 0);
    s04_biu_type              : in  std_logic_vector(2 downto 0);
    s04_biu_prot              : in  std_logic_vector(2 downto 0);
    s04_biu_lock              : in  std_logic;
    s04_biu_we                : in  std_logic;
    s04_biu_q                 : out std_logic_vector(63 downto 0);
    s04_biu_ack               : out std_logic;
    s04_biu_err               : out std_logic;

    -- BIU slave interface 5
    s05_biu_stb               : in  std_logic;
    s05_biu_stb_ack           : out std_logic;
    s05_biu_d_ack             : out std_logic;
    s05_biu_d                 : in  std_logic_vector(63 downto 0);
    s05_biu_adri              : in  std_logic_vector(63 downto 0);
    s05_biu_adro              : out std_logic_vector(63 downto 0);
    s05_biu_size              : in  std_logic_vector(2 downto 0);
    s05_biu_type              : in  std_logic_vector(2 downto 0);
    s05_biu_prot              : in  std_logic_vector(2 downto 0);
    s05_biu_lock              : in  std_logic;
    s05_biu_we                : in  std_logic;
    s05_biu_q                 : out std_logic_vector(63 downto 0);
    s05_biu_ack               : out std_logic;
    s05_biu_err               : out std_logic;

    -- BIU slave interface 6
    s06_biu_stb               : in  std_logic;
    s06_biu_stb_ack           : out std_logic;
    s06_biu_d_ack             : out std_logic;
    s06_biu_d                 : in  std_logic_vector(63 downto 0);
    s06_biu_adri              : in  std_logic_vector(63 downto 0);
    s06_biu_adro              : out std_logic_vector(63 downto 0);
    s06_biu_size              : in  std_logic_vector(2 downto 0);
    s06_biu_type              : in  std_logic_vector(2 downto 0);
    s06_biu_prot              : in  std_logic_vector(2 downto 0);
    s06_biu_lock              : in  std_logic;
    s06_biu_we                : in  std_logic;
    s06_biu_q                 : out std_logic_vector(63 downto 0);
    s06_biu_ack               : out std_logic;
    s06_biu_err               : out std_logic;

    -- BIU slave interface 7
    s07_biu_stb               : in  std_logic;
    s07_biu_stb_ack           : out std_logic;
    s07_biu_d_ack             : out std_logic;
    s07_biu_d                 : in  std_logic_vector(63 downto 0);
    s07_biu_adri              : in  std_logic_vector(63 downto 0);
    s07_biu_adro              : out std_logic_vector(63 downto 0);
    s07_biu_size              : in  std_logic_vector(2 downto 0);
    s07_biu_type              : in  std_logic_vector(2 downto 0);
    s07_biu_prot              : in  std_logic_vector(2 downto 0);
    s07_biu_lock              : in  std_logic;
    s07_biu_we                : in  std_logic;
    s07_biu_q                 : out std_logic_vector(63 downto 0);
    s07_biu_ack               : out std_logic;
    s07_biu_err               : out std_logic
  );
end entity peripheral_mpram_tl_vhdl;

architecture rtl of peripheral_mpram_tl_vhdl is
begin

  u_peripheral : entity work.peripheral_mpram_tl
    port map (
      rst                       => rst,
      clk                       => clk,
      biu_stb_i(0)              => s00_biu_stb,
      biu_stb_i(1)              => s01_biu_stb,
      biu_stb_i(2)              => s02_biu_stb,
      biu_stb_i(3)              => s03_biu_stb,
      biu_stb_i(4)              => s04_biu_stb,
      biu_stb_i(5)              => s05_biu_stb,
      biu_stb_i(6)              => s06_biu_stb,
      biu_stb_i(7)              => s07_biu_stb,
      biu_stb_ack_o(0)          => s00_biu_stb_ack,
      biu_stb_ack_o(1)          => s01_biu_stb_ack,
      biu_stb_ack_o(2)          => s02_biu_stb_ack,
      biu_stb_ack_o(3)          => s03_biu_stb_ack,
      biu_stb_ack_o(4)          => s04_biu_stb_ack,
      biu_stb_ack_o(5)          => s05_biu_stb_ack,
      biu_stb_ack_o(6)          => s06_biu_stb_ack,
      biu_stb_ack_o(7)          => s07_biu_stb_ack,
      biu_d_ack_o(0)            => s00_biu_d_ack,
      biu_d_ack_o(1)            => s01_biu_d_ack,
      biu_d_ack_o(2)            => s02_biu_d_ack,
      biu_d_ack_o(3)            => s03_biu_d_ack,
      biu_d_ack_o(4)            => s04_biu_d_ack,
      biu_d_ack_o(5)            => s05_biu_d_ack,
      biu_d_ack_o(6)            => s06_biu_d_ack,
      biu_d_ack_o(7)            => s07_biu_d_ack,
      biu_d_i(0)                => s00_biu_d,
      biu_d_i(1)                => s01_biu_d,
      biu_d_i(2)                => s02_biu_d,
      biu_d_i(3)                => s03_biu_d,
      biu_d_i(4)                => s04_biu_d,
      biu_d_i(5)                => s05_biu_d,
      biu_d_i(6)                => s06_biu_d,
      biu_d_i(7)                => s07_biu_d,
      biu_adri_i(0)             => s00_biu_adri,
      biu_adri_i(1)             => s01_biu_adri,
      biu_adri_i(2)             => s02_biu_adri,
      biu_adri_i(3)             => s03_biu_adri,
      biu_adri_i(4)             => s04_biu_adri,
      biu_adri_i(5)             => s05_biu_adri,
      biu_adri_i(6)             => s06_biu_adri,
      biu_adri_i(7)             => s07_biu_adri,
      biu_adro_o(0)             => s00_biu_adro,
      biu_adro_o(1)             => s01_biu_adro,
      biu_adro_o(2)             => s02_biu_adro,
      biu_adro_o(3)             => s03_biu_adro,
      biu_adro_o(4)             => s04_biu_adro,
      biu_adro_o(5)             => s05_biu_adro,
      biu_adro_o(6)             => s06_biu_adro,
      biu_adro_o(7)             => s07_biu_adro,
      biu_size_i(0)             => s00_biu_size,
      biu_size_i(1)             => s01_biu_size,
      biu_size_i(2)             => s02_biu_size,
      biu_size_i(3)             => s03_biu_size,
      biu_size_i(4)             => s04_biu_size,
      biu_size_i(5)             => s05_biu_size,
      biu_size_i(6)             => s06_biu_size,
      biu_size_i(7)             => s07_biu_size,
      biu_type_i(0)             => s00_biu_type,
      biu_type_i(1)             => s01_biu_type,
      biu_type_i(2)             => s02_biu_type,
      biu_type_i(3)             => s03_biu_type,
      biu_type_i(4)             => s04_biu_type,
      biu_type_i(5)             => s05_biu_type,
      biu_type_i(6)             => s06_biu_type,
      biu_type_i(7)             => s07_biu_type,
      biu_prot_i(0)             => s00_biu_prot,
      biu_prot_i(1)             => s01_biu_prot,
      biu_prot_i(2)             => s02_biu_prot,
      biu_prot_i(3)             => s03_biu_prot,
      biu_prot_i(4)             => s04_biu_prot,
      biu_prot_i(5)             => s05_biu_prot,
      biu_prot_i(6)             => s06_biu_prot,
      biu_prot_i(7)             => s07_biu_prot,
      biu_lock_i(0)             => s00_biu_lock,
      biu_lock_i(1)             => s01_biu_lock,
      biu_lock_i(2)             => s02_biu_lock,
      biu_lock_i(3)             => s03_biu_lock,
      biu_lock_i(4)             => s04_biu_lock,
      biu_lock_i(5)             => s05_biu_lock,
      biu_lock_i(6)             => s06_biu_lock,
      biu_lock_i(7)             => s07_biu_lock,
      biu_we_i(0)               => s00_biu_we,
      biu_we_i(1)               => s01_biu_we,
      biu_we_i(2)               => s02_biu_we,
      biu_we_i(3)               => s03_biu_we,
      biu_we_i(4)               => s04_biu_we,
      biu_we_i(5)               => s05_biu_we,
      biu_we_i(6)               => s06_biu_we,
      biu_we_i(7)               => s07_biu_we,
      biu_q_o(0)                => s00_biu_q,
      biu_q_o(1)                => s01_biu_q,
      biu_q_o(2)                => s02_biu_q,
      biu_q_o(3)                => s03_biu_q,
      biu_q_o(4)                => s04_biu_q,
      biu_q_o(5)                => s05_biu_q,
      biu_q_o(6)                => s06_biu_q,
      biu_q_o(7)                => s07_biu_q,
      biu_ack_o(0)              => s00_biu_ack,
      biu_ack_o(1)              => s01_biu_ack,
      biu_ack_o(2)              => s02_biu_ack,
      biu_ack_o(3)              => s03_biu_ack,
      biu_ack_o(4)              => s04_biu_ack,
      biu_ack_o(5)              => s05_biu_ack,
      biu_ack_o(6)              => s06_biu_ack,
      biu_ack_o(7)              => s07_biu_ack,
      biu_err_o(0)              => s00_biu_err,
      biu_err_o(1)              => s01_biu_err,
      biu_err_o(2)              => s02_biu_err,
      biu_err_o(3)              => s03_biu_err,
      biu_err_o(4)              => s04_biu_err,
      biu_err_o(5)              => s05_biu_err,
      biu_err_o(6)              => s06_biu_err,
      biu_err_o(7)              => s07_biu_err
    );

end architecture rtl;
