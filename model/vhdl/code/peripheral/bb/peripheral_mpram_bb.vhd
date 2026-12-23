-- Multi-port static RAM model on BackBone.
-- Byte addresses are relative to BASE_ADDR. Each memory word holds four bytes.
-- All ports share the clock, reset, and byte-addressed memory window.
-- Port zero occupies the least significant bits of every bus signal.
-- Read outputs sample the old word when a write completes on the same edge.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Expose one shared memory through independently controlled BackBone ports.

entity peripheral_mpram_bb is
  generic (
    -- Port count, shared word capacity and address mapping for this RAM.
    PORTS       : positive              := 2;
    DEPTH_WORDS : positive              := 256;
    BASE_ADDR   : unsigned(31 downto 0) := x"00000180"
  );
  port (
    -- BackBone clock and active-high power-up reset.
    mclk    : in    std_logic;
    puc_rst : in    std_logic;

    -- BackBone bus interface.
    per_addr : in    std_logic_vector(14 * PORTS - 1 downto 0);
    per_en   : in    std_logic_vector(PORTS - 1 downto 0);
    per_we   : in    std_logic_vector(2 * PORTS - 1 downto 0);
    per_din  : in    std_logic_vector(16 * PORTS - 1 downto 0);
    per_dout : out   std_logic_vector(16 * PORTS - 1 downto 0)
  );
end entity;

-- Collect pending writes from every port before updating shared storage.

architecture rtl of peripheral_mpram_bb is

  -- Memory extent in bytes for address validation.
  constant WINDOW_SIZE : positive := DEPTH_WORDS * 4;

  -- Response encodings for success, target failure and decode failure.
  constant RESP_OKAY   : integer := 0;
  constant RESP_SLVERR : integer := 2;
  constant RESP_DECERR : integer := 3;

  -- Represent one 32-bit memory word.

  subtype word_t is unsigned(31 downto 0);

  -- Index the memory by word offset within the configured window.

  type ram_t is array (0 to DEPTH_WORDS - 1) of word_t;

  -- Keep the staged write and protocol state for one interface.

  type state_t is record
    -- One staged write. A bus adapter commits it only when the transfer completes.
    write_index : integer;
    write_mask  : integer;
    write_data  : word_t;
  end record;

  -- Pair the returned word with its access status.

  type result_t is record
    -- Read value and error indication for the decoded access.
    data : word_t;
    err  : integer;
  end record;

  -- Carry the destination word, enabled lanes and data for a pending write.

  type write_t is record
    -- Destination word, selected bytes and write payload.
    index : integer;
    mask  : integer;
    data  : word_t;
  end record;

  -- Keep write requests in port order for collision resolution.

  type write_array_t is array (0 to PORTS - 1) of write_t;

  -- Initialize storage once. Bus reset clears transactions and preserves RAM.
  signal ram : ram_t := (others => (others => '0'));

  -- Each port contributes one candidate write to the shared memory update.
  signal requests : write_array_t;

  -- Convert an integer into a 32-bit unsigned word.

  function word (
    -- Nonnegative value to encode as an unsigned word.
    n : integer
  ) return word_t is
  begin

    return to_unsigned(n, 32);

  end function;

  -- Shift a word left and fill the vacated low bits with zeros.

  function shl (
    -- Input word and left shift count in bits.
    v : word_t;
    n : integer
  ) return word_t is
  begin

    return shift_left(v, n);

  end function;

  -- Compute a power of two for address and mask arithmetic.

  function pow2 (
    -- Exponent used as the left shift count.
    n : integer
  ) return integer is
  begin

    return to_integer(shift_left(to_unsigned(1, 32), n));

  end function;

  -- Extract an unsigned bit field from a word.

  function field (
    -- Source word, starting bit and field width.
    v : word_t;
    lo : integer;
    width : integer
  ) return integer is
  begin

    return to_integer(shift_right(v, lo) and to_unsigned(pow2(width) - 1, 32));

  end function;

  -- Return the selected bit as zero or one.

  function bitval (
    -- Integer operand and zero-based bit index.
    n : integer;
    k : integer
  ) return integer is
  begin

    return to_integer(shift_right(to_unsigned(n, 32), k) and to_unsigned(1, 32));

  end function;

  -- Test whether the selected bit is set.

  function has (
    -- Integer operand and bit position to test.
    n : integer;
    k : integer
  ) return boolean is
  begin

    return bitval(n, k) = 1;

  end function;

  -- Expand each enabled lane to eight set bits.

  function byte_mask (
    -- Each low-order bit enables one byte.
    m : integer
  ) return word_t is

    -- Accumulate the expanded bit mask for the selected byte lanes.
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

  -- Map a driven logic one to one and other levels to zero.

  function bit_in (
    -- Bus logic level to interpret as an integer.
    v : std_logic
  ) return integer is
  begin

    if v = '1' then
      return 1;
    end if;

    return 0;

  end function;

  -- Drive a logic one for any nonzero value.

  function bit_out (
    -- Integer value to drive on a single bus line.
    v : integer
  ) return std_logic is
  begin

    if v /= 0 then
      return '1';
    end if;

    return '0';

  end function;

  -- Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
  -- The base-address check prevents address-space wrap in the decoded window.

  function decode (
    -- Byte address to locate in the target window.
    addr : word_t
  ) return integer is

    -- Byte offset from the configured base address.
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

  procedure access_ram (
    -- Store pending write information in the caller's transaction state.
    variable s : inout state_t;
    -- Read the current memory image before committing any staged write.
    signal contents : in ram_t;
    -- Byte address, write control, payload and byte mask.
    addr : in word_t;
    wr   : in integer;
    data : in word_t;
    mask : in integer;
    -- Return the memory data and access status to the bus adapter.
    variable result : out result_t
  ) is

    -- Word index returned by the address decoder.
    variable index : integer;

  begin

    result := (data => word(0), err => RESP_OKAY);
    index  := decode(addr);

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

  -- Construct the idle transaction state used at reset.

  function reset_state return state_t is

    -- Assemble the initial values of the interface state fields.
    variable s : state_t;

  begin

    s.write_index := 0;
    s.write_mask  := 0;
    s.write_data  := word(0);
    return s;

  end function;

begin

  -- Validate the complete RAM window.
  assert BASE_ADDR(1 downto 0) = "00"
    report "BASE_ADDR must be word aligned" severity failure;
  assert BASE_ADDR <= unsigned'(x"FFFFFFFF") - word(WINDOW_SIZE - 1)
    report "RAM window exceeds the address space" severity failure;
  assert resize(BASE_ADDR, 33) + to_unsigned(WINDOW_SIZE, 33) <= to_unsigned(32768, 33)
    report "RAM window exceeds the BackBone address space" severity failure;

  -- Commit writes together. On a byte collision, the lowest port index wins.
  -- Writes to different bytes of a word are merged, including across ports.
  p_memory_write : process (mclk)
  begin

    if rising_edge(mclk) and puc_rst = '0' then

      for p in PORTS - 1 downto 0 loop

        for lane in 0 to 3 loop

          if has(requests(p).mask, lane) then
            ram(requests(p).index)(8 * lane + 7 downto 8 * lane) <=
                                                                    requests(p).data(8 * lane + 7 downto 8 * lane);
          end if;

        end loop;

      end loop;

    end if;

  end process p_memory_write;

  -- Each port has independent bus protocol state and at most one write request.

  gen_bus_port : for port_id in 0 to PORTS - 1 generate
    -- Current and next transaction state for this interface.
    signal q          : state_t := reset_state;
    signal next_state : state_t := reset_state;

  begin
    requests(port_id) <= (index => next_state.write_index,
                           mask => next_state.write_mask, data => next_state.write_data);

    -- Drive bus outputs and compute the next state from the current clock cycle.
    p_next_state : process (all)

      -- Compute the next transaction state and the outgoing bus values.
      variable s          : state_t;
      variable res        : result_t;
      variable addr       : word_t;
      variable high       : integer;
      variable p_puc_rst  : integer;
      variable p_per_addr : integer;
      variable p_per_en   : integer;
      variable p_per_we   : integer;
      variable p_per_din  : integer;
      variable p_per_dout : integer;

    begin

      p_puc_rst    := bit_in(puc_rst);
      p_per_addr   := to_integer(unsigned(per_addr(14 * (port_id + 1) - 1 downto 14 * port_id)));
      p_per_en     := bit_in(per_en(port_id));
      p_per_we     := to_integer(unsigned(per_we(2 * (port_id + 1) - 1 downto 2 * port_id)));
      p_per_din    := to_integer(unsigned(per_din(16 * (port_id + 1) - 1 downto 16 * port_id)));
      p_per_dout   := 0;
      s            := q;
      s.write_mask := 0;
      res.data     := word(0);
      res.err      := RESP_OKAY;

      if (p_puc_rst = 1) then
        s := reset_state;
      else
        -- BackBone addresses 16-bit words. Unselected devices drive zero.
        -- The word-address LSB selects the low or high half of the RAM word.
        if p_per_en = 1 then
          addr := shl(word(p_per_addr), 1);
          high := field(addr, 1, 1);
          if p_per_we = 0 then
            access_ram(s, ram, addr, 0, word(0), 3 * pow2(2 * high), res);
            p_per_dout := field(res.data, 16 * high, 16);
          else
            -- The native interface has no error response; unmapped writes are ignored.
            access_ram(s, ram, addr, 1, shl(word(p_per_din), 16 * high),
                       p_per_we * pow2(2 * high), res);
          end if;
        end if;
      end if;

      -- Publish the updated state and interface outputs.
      next_state                                           <= s;
      per_dout(16 * (port_id + 1) - 1 downto 16 * port_id) <= std_logic_vector(to_unsigned(p_per_dout, 16));

    end process p_next_state;

    -- Commit the next state on the clock edge and apply the interface reset.
    p_state_registers : process (mclk, puc_rst)
    begin

      if puc_rst = '1' then
        q <= reset_state;
      elsif rising_edge(mclk) then
        q <= next_state;
      end if;

    end process p_state_registers;

  end generate gen_bus_port;

end architecture;
