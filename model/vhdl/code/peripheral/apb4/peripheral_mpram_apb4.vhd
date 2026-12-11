-- Multi-port static RAM model on APB4.
-- Byte addresses are relative to BASE_ADDR. Each memory word holds four bytes.
-- All ports share the clock, reset, and byte-addressed memory window.
-- Port zero occupies the least significant bits of every bus signal.
-- Read outputs sample the old word when a write completes on the same edge.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity peripheral_mpram_apb4 is
  generic (
    PORTS              : positive              := 2;
    DEPTH_WORDS        : positive              := 256;
    BASE_ADDR     : unsigned(31 downto 0) := x"00000000"
  );
  port (
    pclk    : in  std_logic;
    presetn : in  std_logic;

    -- APB4 bus interface.
    psel    : in  std_logic_vector(PORTS - 1 downto 0);
    penable : in  std_logic_vector(PORTS - 1 downto 0);
    paddr   : in  std_logic_vector(32 * PORTS - 1 downto 0);
    pwrite  : in  std_logic_vector(PORTS - 1 downto 0);
    pprot   : in  std_logic_vector(3 * PORTS - 1 downto 0);
    pwdata  : in  std_logic_vector(32 * PORTS - 1 downto 0);
    pstrb   : in  std_logic_vector(4 * PORTS - 1 downto 0);
    prdata  : out std_logic_vector(32 * PORTS - 1 downto 0);
    pready  : out std_logic_vector(PORTS - 1 downto 0);
    pslverr : out std_logic_vector(PORTS - 1 downto 0)
  );
end entity;

architecture rtl of peripheral_mpram_apb4 is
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

    -- Transaction state for the bus interface.
    -- Saved APB4 setup phase and byte strobes.
    setup      : integer;
    address    : word_t;
    wr         : integer;
    value      : word_t;
    mask       : integer;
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
    s.setup := 0;
    s.address := word(0);
    s.wr := 0;
    s.value := word(0);
    s.mask := 0;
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

  -- Commit writes together. On a byte collision, the lowest port index wins.
  -- Writes to different bytes of a word are merged, including across ports.
  memory_write : process(pclk)
  begin
    if rising_edge(pclk) and presetn = '1' then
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
      variable mask      : integer;
      variable p_presetn : integer;
      variable p_psel    : integer;
      variable p_penable : integer;
      variable p_paddr   : word_t;
      variable p_pwrite  : integer;
      variable p_pprot   : integer;
      variable p_pwdata  : word_t;
      variable p_pstrb   : integer;
      variable p_prdata  : word_t;
      variable p_pready  : integer;
      variable p_pslverr : integer;
    begin
      p_presetn := bit_in(presetn);
      p_psel    := bit_in(psel(port_id));
      p_penable := bit_in(penable(port_id));
      p_paddr   := unsigned(paddr(32 * (port_id + 1) - 1 downto 32 * port_id));
      p_pwrite  := bit_in(pwrite(port_id));
      p_pprot   := to_integer(unsigned(pprot(3 * (port_id + 1) - 1 downto 3 * port_id)));
      p_pwdata  := unsigned(pwdata(32 * (port_id + 1) - 1 downto 32 * port_id));
      p_pstrb   := to_integer(unsigned(pstrb(4 * (port_id + 1) - 1 downto 4 * port_id)));
      p_prdata  := word(0);
      p_pready  := 0;
      p_pslverr := 0;
      s         := q;
      s.write_mask := 0;
      res.data  := word(0);
      res.err   := RESP_OKAY;
      if (p_presetn = 0) then
        s := reset_state;
      else

        -- Capture SETUP and commit only in the ACCESS phase.
        -- PPROT is accepted without enforcing an access policy.
        if (p_psel = 0) then
          s.setup := 0;
        else
          if (p_penable = 0) then
            s.setup   := 1;
            s.address := p_paddr;
            s.wr      := p_pwrite;
            s.value   := p_pwdata;
            s.mask    := p_pstrb;
          else
            -- Complete ACCESS from the saved SETUP values and return any access error.
            p_pready := 1;
            if ((s.setup = 0) or (lanes(s.address, 2) = 0)) then
              p_pslverr := 1;
            else
              mask := s.mask;
              if (s.wr = 0) then
                mask := 15;
              end if;
              access_ram(s, ram, s.address, s.wr, s.value, mask, res);
              p_prdata := res.data;
              if (res.err /= RESP_OKAY) then
                p_pslverr := 1;
              end if;
            end if;
            s.setup := 0;
          end if;
        end if;
      end if;

      -- Publish the updated state and interface outputs.
      next_state <= s;
      prdata(32 * (port_id + 1) - 1 downto 32 * port_id)     <= std_logic_vector(p_prdata);
      pready(port_id)     <= bit_out(p_pready);
      pslverr(port_id)    <= bit_out(p_pslverr);
    end process;

    -- Commit the next state on the clock edge and apply the interface reset.
    registers : process(pclk, presetn)
    begin
      if presetn = '0' then
        q <= reset_state;
      elsif rising_edge(pclk) then
        q <= next_state;
      end if;
    end process;
  end generate;
end architecture;
