-- Multi-port static RAM model on AHB4.
-- Byte addresses are relative to BASE_ADDR. Each memory word holds four bytes.
-- All ports share the clock, reset, and byte-addressed memory window.
-- Port zero occupies the least significant bits of every bus signal.
-- Read outputs sample the old word when a write completes on the same edge.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Expose one shared memory through independently controlled AHB4 ports.

entity peripheral_mpram_ahb4 is
  generic (
    -- Port count, shared word capacity and address mapping for this RAM.
    PORTS       : positive              := 2;
    DEPTH_WORDS : positive              := 256;
    BASE_ADDR   : unsigned(31 downto 0) := x"00000000"
  );
  port (
    -- AHB4 clock and reset for the transfer interface.
    hclk    : in    std_logic;
    hresetn : in    std_logic;

    -- AHB4 address and control phase.
    hsel      : in    std_logic_vector(PORTS - 1 downto 0);
    haddr     : in    std_logic_vector(32 * PORTS - 1 downto 0);
    htrans    : in    std_logic_vector(2 * PORTS - 1 downto 0);
    hwrite    : in    std_logic_vector(PORTS - 1 downto 0);
    hsize     : in    std_logic_vector(3 * PORTS - 1 downto 0);
    hburst    : in    std_logic_vector(3 * PORTS - 1 downto 0);
    hprot     : in    std_logic_vector(4 * PORTS - 1 downto 0);
    hmastlock : in    std_logic_vector(PORTS - 1 downto 0);

    -- AHB4 data phase and response.
    hwdata    : in    std_logic_vector(32 * PORTS - 1 downto 0);
    hready    : in    std_logic_vector(PORTS - 1 downto 0);
    hrdata    : out   std_logic_vector(32 * PORTS - 1 downto 0);
    hreadyout : out   std_logic_vector(PORTS - 1 downto 0);
    hresp     : out   std_logic_vector(PORTS - 1 downto 0)
  );
end entity;

-- Collect pending writes from every port before updating shared storage.

architecture rtl of peripheral_mpram_ahb4 is

  -- Memory extent in bytes for address validation.
  constant WINDOW_SIZE : positive := DEPTH_WORDS * 4;

  -- Response encodings for success, target failure and decode failure.
  constant RESP_OKAY   : integer := 0;
  constant RESP_SLVERR : integer := 2;
  constant RESP_DECERR : integer := 3;

  -- Bus protocol encodings.
  constant HTRANS_NONSEQ : integer := 2;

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

    -- Transaction state for the bus interface.
    -- Saved AHB4 address phase and error response state.
    pending     : integer;
    address     : word_t;
    wr          : integer;
    size        : integer;
    error_phase : integer;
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

  -- Compute a bitwise intersection of two integer masks.

  function iand (
    -- Integer operands interpreted as unsigned bit vectors.
    a : integer;
    b : integer
  ) return integer is
  begin

    return to_integer(to_unsigned(a, 32) and to_unsigned(b, 32));

  end function;

  -- Derive enabled byte lanes and reject invalid alignment or size.

  function lanes (
    -- Byte address and encoded transfer size.
    addr : word_t;
    size : integer
  ) return integer is

    -- Byte offset within a word and transfer length in bytes.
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
    s.pending     := 0;
    s.address     := word(0);
    s.wr          := 0;
    s.size        := 0;
    s.error_phase := 0;
    return s;

  end function;

begin

  -- Validate the complete RAM window.
  assert BASE_ADDR(1 downto 0) = "00"
    report "BASE_ADDR must be word aligned" severity failure;
  assert BASE_ADDR <= unsigned'(x"FFFFFFFF") - word(WINDOW_SIZE - 1)
    report "RAM window exceeds the address space" severity failure;

  -- Commit writes together. On a byte collision, the lowest port index wins.
  -- Writes to different bytes of a word are merged, including across ports.
  p_memory_write : process (hclk)
  begin

    if rising_edge(hclk) and hresetn = '1' then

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
      variable s           : state_t;
      variable res         : result_t;
      variable trial       : state_t;
      variable mask        : integer;
      variable p_hresetn   : integer;
      variable p_hsel      : integer;
      variable p_haddr     : word_t;
      variable p_htrans    : integer;
      variable p_hwrite    : integer;
      variable p_hsize     : integer;
      variable p_hburst    : integer;
      variable p_hprot     : integer;
      variable p_hmastlock : integer;
      variable p_hwdata    : word_t;
      variable p_hready    : integer;
      variable p_hrdata    : word_t;
      variable p_hreadyout : integer;
      variable p_hresp     : integer;

    begin

      p_hresetn    := bit_in(hresetn);
      p_hsel       := bit_in(hsel(port_id));
      p_haddr      := unsigned(haddr(32 * (port_id + 1) - 1 downto 32 * port_id));
      p_htrans     := to_integer(unsigned(htrans(2 * (port_id + 1) - 1 downto 2 * port_id)));
      p_hwrite     := bit_in(hwrite(port_id));
      p_hsize      := to_integer(unsigned(hsize(3 * (port_id + 1) - 1 downto 3 * port_id)));
      p_hburst     := to_integer(unsigned(hburst(3 * (port_id + 1) - 1 downto 3 * port_id)));
      p_hprot      := to_integer(unsigned(hprot(4 * (port_id + 1) - 1 downto 4 * port_id)));
      p_hmastlock  := bit_in(hmastlock(port_id));
      p_hwdata     := unsigned(hwdata(32 * (port_id + 1) - 1 downto 32 * port_id));
      p_hready     := bit_in(hready(port_id));
      p_hrdata     := word(0);
      p_hreadyout  := 0;
      p_hresp      := 0;
      s            := q;
      s.write_mask := 0;
      res.data     := word(0);
      res.err      := RESP_OKAY;

      if (p_hresetn = 0) then
        s := reset_state;
      else
        -- The address phase is pipelined; write data belongs to the saved address phase.
        -- The master generates burst addresses; protection and lock arbitration are external.
        p_hreadyout := 1;
        if (s.pending = 1) then
          -- Complete the second cycle of the AHB4 error response.
          if (s.error_phase = 1) then
            p_hresp := 1;
            if (p_hready = 1) then
              s.pending     := 0;
              s.error_phase := 0;
            end if;
          else
            -- Stage register side effects until HREADY completes the data phase.
            trial    := s;
            mask     := lanes(s.address, s.size);
            res.err  := RESP_SLVERR;
            res.data := word(0);
            if (mask /= 0) then
              access_ram(trial, ram, s.address, s.wr, p_hwdata, mask, res);
            end if;
            if (res.err /= RESP_OKAY) then
              p_hresp       := 1;
              p_hreadyout   := 0;
              s.error_phase := 1;
            else
              p_hrdata := res.data;
              if (p_hready = 1) then
                s         := trial;
                s.pending := 0;
              end if;
            end if;
          end if;
        end if;

        -- Capture the next selected NONSEQ or SEQ address phase.
        if ((p_hready = 1) and (p_hreadyout = 1) and (p_hsel = 1) and (p_htrans >= HTRANS_NONSEQ)) then
          s.pending     := 1;
          s.address     := p_haddr;
          s.wr          := p_hwrite;
          s.size        := p_hsize;
          s.error_phase := 0;
        end if;
      end if;

      -- Publish the updated state and interface outputs.
      next_state                                         <= s;
      hrdata(32 * (port_id + 1) - 1 downto 32 * port_id) <= std_logic_vector(p_hrdata);
      hreadyout(port_id)                                 <= bit_out(p_hreadyout);
      hresp(port_id)                                     <= bit_out(p_hresp);

    end process p_next_state;

    -- Commit the next state on the clock edge and apply the interface reset.
    p_state_registers : process (hclk, hresetn)
    begin

      if hresetn = '0' then
        q <= reset_state;
      elsif rising_edge(hclk) then
        q <= next_state;
      end if;

    end process p_state_registers;

  end generate gen_bus_port;

end architecture;
