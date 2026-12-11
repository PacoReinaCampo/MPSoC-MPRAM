-- Multi-port static RAM model on Wishbone.
-- Byte addresses are relative to BASE_ADDR. Each memory word holds four bytes.
-- All ports share the clock, reset, and byte-addressed memory window.
-- Port zero occupies the least significant bits of every bus signal.
-- Read outputs sample the old word when a write completes on the same edge.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity peripheral_mpram_wb is
  generic (
    PORTS              : positive              := 2;
    DEPTH_WORDS        : positive              := 256;
    WB_WORD_ADDRESSING : integer               := 0;
    BASE_ADDR          : unsigned(31 downto 0) := x"00000000"
  );
  port (
    clk_i   : in  std_logic;
    rst_i   : in  std_logic;

    -- Wishbone bus interface.
    adr_i   : in  std_logic_vector(32 * PORTS - 1 downto 0);
    dat_i   : in  std_logic_vector(32 * PORTS - 1 downto 0);
    sel_i   : in  std_logic_vector(4 * PORTS - 1 downto 0);
    we_i    : in  std_logic_vector(PORTS - 1 downto 0);
    cyc_i   : in  std_logic_vector(PORTS - 1 downto 0);
    stb_i   : in  std_logic_vector(PORTS - 1 downto 0);
    dat_o   : out std_logic_vector(32 * PORTS - 1 downto 0);
    ack_o   : out std_logic_vector(PORTS - 1 downto 0);
    err_o   : out std_logic_vector(PORTS - 1 downto 0)
  );
end entity;

architecture rtl of peripheral_mpram_wb is
  subtype word_t is unsigned(31 downto 0);
  type ram_t is array (0 to DEPTH_WORDS - 1) of word_t;
  constant WINDOW_SIZE : positive := DEPTH_WORDS * 4;

  constant RESP_OKAY   : integer := 0;
  constant RESP_SLVERR : integer := 2;
  constant RESP_DECERR : integer := 3;

  type state_t is record
    -- One staged write. A bus adapter commits it only when the transfer completes.
    write_index : integer;
    write_mask  : integer;
    write_data  : word_t;

  end record;

  type result_t is record
    data : word_t;
    err  : integer;
  end record;

  -- Initialize storage once. Bus reset clears transactions and preserves RAM.
  signal ram : ram_t := (others => (others => '0'));

  function word(n : integer) return word_t is
  begin
    return to_unsigned(n, 32);
  end function;

  function shl(v : word_t; n : integer) return word_t is
  begin
    return shift_left(v, n);
  end function;

  function pow2(n : integer) return integer is
  begin
    return to_integer(shift_left(to_unsigned(1, 32), n));
  end function;

  function field(v : word_t; lo, width : integer) return integer is
  begin
    return to_integer(shift_right(v, lo) and to_unsigned(pow2(width) - 1, 32));
  end function;

  function bitval(n, k : integer) return integer is
  begin
    return to_integer(shift_right(to_unsigned(n, 32), k) and to_unsigned(1, 32));
  end function;

  function has(n, k : integer) return boolean is
  begin
    return bitval(n, k) = 1;
  end function;

  function byte_mask(m : integer) return word_t is
    variable v : word_t;
  begin
    v := word(0);
    for k in 0 to 4 - 1 loop
      if has(m, k) then
        v := (v or shl(word(255), (8 * k)));
      end if;
    end loop;
    return v;
  end function;

  function iand(a, b : integer) return integer is
  begin
    return to_integer(to_unsigned(a, 32) and to_unsigned(b, 32));
  end function;

  function lanes(addr : word_t; size : integer) return integer is
    variable lo : integer;
    variable n  : integer;
  begin
    if ((size < 0) or (size > 2)) then
      return 0;
    end if;
    lo := field(addr, 0, 2);
    n  := pow2(size);
    if (iand(lo, (n - 1)) /= 0) then
      return 0;
    end if;
    return ((pow2(n) - 1) * pow2(lo));
  end function;

  function bit_in(v : std_logic) return integer is
  begin
    if v = '1' then
      return 1;
    end if;
    return 0;
  end function;

  function bit_out(v : integer) return std_logic is
  begin
    if v /= 0 then
      return '1';
    end if;
    return '0';
  end function;

  -- Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
  -- The base-address check prevents address-space wrap in the decoded window.
  function decode(addr : word_t) return integer is
    variable delta : word_t;
  begin
    delta := addr - BASE_ADDR;
    if delta >= word(WINDOW_SIZE) then
      return -1;
    end if;
    return to_integer(delta) / 4;
  end function;

  -- Service one read or stage one byte-enabled write for the calling port.
  -- The bus adapter separately checks protocol-specific alignment and strobes.
  procedure access_ram(
    variable s : inout state_t;
    signal contents : in ram_t;
    addr : in word_t;
    wr : in integer;
    data : in word_t;
    mask : in integer;
    variable result : out result_t
  ) is
    variable index : integer;
  begin
    result := (data => word(0), err => RESP_OKAY);
    index := decode(addr);
    if index < 0 then
      result.err := RESP_DECERR;
    elsif wr = 0 then
      result.data := contents(index) and byte_mask(mask);
    else
      s.write_index := index;
      s.write_mask  := mask;
      s.write_data  := data;
    end if;
  end procedure;

  function reset_state return state_t is
    variable s : state_t;
  begin
    s.write_index := 0;
    s.write_mask  := 0;
    s.write_data  := word(0);
    return s;
  end function;

  type write_t is record
    index : integer;
    mask  : integer;
    data  : word_t;
  end record;
  type write_array_t is array (0 to PORTS - 1) of write_t;
  signal requests : write_array_t;
begin

  -- Validate the complete RAM window.
  assert BASE_ADDR(1 downto 0) = "00"
    report "BASE_ADDR must be word aligned" severity failure;
  assert BASE_ADDR <= unsigned'(x"FFFFFFFF") - word(WINDOW_SIZE - 1)
    report "RAM window exceeds the address space" severity failure;
  assert WB_WORD_ADDRESSING = 0 or WB_WORD_ADDRESSING = 1
    report "WB_WORD_ADDRESSING must be 0 or 1" severity failure;

  -- Commit writes together. On a byte collision, the lowest port index wins.
  -- Writes to different bytes of a word are merged, including across ports.
  memory_write : process(clk_i)
  begin
    if rising_edge(clk_i) and rst_i = '0' then
      for p in PORTS - 1 downto 0 loop
        for lane in 0 to 3 loop
          if has(requests(p).mask, lane) then
            ram(requests(p).index)(8 * lane + 7 downto 8 * lane) <=
              requests(p).data(8 * lane + 7 downto 8 * lane);
          end if;
        end loop;
      end loop;
    end if;
  end process;

  -- Each port has independent bus protocol state and at most one write request.
  bus_port : for port_id in 0 to PORTS - 1 generate
    signal q, next_state : state_t := reset_state;
  begin
    requests(port_id) <= (index => next_state.write_index,
                          mask => next_state.write_mask, data => next_state.write_data);

    -- Drive bus outputs and compute the next state from the current clock cycle.
    next_logic : process(all)
      variable s         : state_t;
      variable res       : result_t;
      variable addr      : word_t;
      variable valid     : boolean;
      variable p_rst_i   : integer;
      variable p_adr_i   : word_t;
      variable p_dat_i   : word_t;
      variable p_sel_i   : integer;
      variable p_we_i    : integer;
      variable p_cyc_i   : integer;
      variable p_stb_i   : integer;
      variable p_dat_o   : word_t;
      variable p_ack_o   : integer;
      variable p_err_o   : integer;
    begin
      p_rst_i   := bit_in(rst_i);
      p_adr_i   := unsigned(adr_i(32 * (port_id + 1) - 1 downto 32 * port_id));
      p_dat_i   := unsigned(dat_i(32 * (port_id + 1) - 1 downto 32 * port_id));
      p_sel_i   := to_integer(unsigned(sel_i(4 * (port_id + 1) - 1 downto 4 * port_id)));
      p_we_i    := bit_in(we_i(port_id));
      p_cyc_i   := bit_in(cyc_i(port_id));
      p_stb_i   := bit_in(stb_i(port_id));
      p_dat_o   := word(0);
      p_ack_o   := 0;
      p_err_o   := 0;
      s         := q;
      s.write_mask := 0;
      res.data  := word(0);
      res.err   := RESP_OKAY;
      if (p_rst_i = 1) then
        s := reset_state;
      else

        -- Classic Wishbone: ACK or ERR terminates the selected transfer at the edge.
        if ((p_cyc_i = 1) and (p_stb_i = 1)) then
          addr     := p_adr_i;
          res.err  := RESP_SLVERR;
          res.data := word(0);
          valid    := true;
          -- Convert a word address to bytes and reject overflow.
          if (WB_WORD_ADDRESSING = 1) then
            if (field(addr, 30, 2) /= 0) then
              valid := false;
            end if;
            addr := shl(addr, 2);
          end if;
          if (valid and (lanes(addr, 2) /= 0)) then
            access_ram(s, ram, addr, p_we_i, p_dat_i, p_sel_i, res);
          end if;
          p_dat_o := res.data;
          if (res.err = RESP_OKAY) then
            p_ack_o := 1;
          else
            p_err_o := 1;
          end if;
        end if;
      end if;

      -- Publish the updated state and interface outputs.
      next_state <= s;
      dat_o(32 * (port_id + 1) - 1 downto 32 * port_id)      <= std_logic_vector(p_dat_o);
      ack_o(port_id)      <= bit_out(p_ack_o);
      err_o(port_id)      <= bit_out(p_err_o);
    end process;

    -- Commit the next state on the clock edge and apply the interface reset.
    registers : process(clk_i)
    begin
      if rising_edge(clk_i) then
        if rst_i = '1' then q <= reset_state;
        else q                <= next_state; end if;
      end if;
    end process;
  end generate;
end architecture;
