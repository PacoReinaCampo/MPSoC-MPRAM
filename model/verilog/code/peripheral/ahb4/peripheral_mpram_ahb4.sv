// Multi-port static RAM model on AHB4.
// Byte addresses are relative to BASE_ADDR. Each memory word holds four bytes.
// All ports share the clock, reset, and byte-addressed memory window.
// Port zero occupies the least significant bits of every bus signal.
// Read outputs sample the old word when a write completes on the same edge.

module peripheral_mpram_ahb4 #(
  // Number of independent bus ports sharing storage.
  parameter int          PORTS       = 2,
  // Capacity in 32-bit words.
  parameter int          DEPTH_WORDS = 256,
  // First byte address mapped to storage.
  parameter logic [31:0] BASE_ADDR   = 32'h00000000
) (
  // Bus clock and reset.
  input logic hclk,
  input logic hresetn,

  // AHB4 address and control phase.
  input logic [PORTS-1:0]       hsel,
  input logic [PORTS-1:0][31:0] haddr,
  input logic [PORTS-1:0][ 1:0] htrans,
  input logic [PORTS-1:0]       hwrite,
  input logic [PORTS-1:0][ 2:0] hsize,
  input logic [PORTS-1:0][ 2:0] hburst,
  input logic [PORTS-1:0][ 3:0] hprot,
  input logic [PORTS-1:0]       hmastlock,

  // AHB4 data phase and response.
  input  logic [PORTS-1:0][31:0] hwdata,
  input  logic [PORTS-1:0]       hready,
  output logic [PORTS-1:0][31:0] hrdata,
  output logic [PORTS-1:0]       hreadyout,
  output logic [PORTS-1:0]       hresp
);
  // Size the byte-addressable memory window.
  localparam int WINDOW_SIZE = DEPTH_WORDS * 4;

  // Encode successful accesses, slave errors and unmapped addresses.
  localparam int RESP_OKAY = 0;
  localparam int RESP_SLVERR = 2;
  localparam int RESP_DECERR = 3;

  // Bus protocol encodings.
  localparam int HTRANS_NONSEQ = 2;

  // Each RAM element holds a 32-bit word.
  typedef logic [31:0] word_t;
  typedef word_t ram_t[0:DEPTH_WORDS-1];

  // Hold the pending write and protocol state for the current transaction.
  typedef struct packed {
    // One staged write. A bus adapter commits it only when the transfer completes.
    int write_index;
    int write_mask;
    word_t write_data;

    // Transaction state for the bus interface.
    // Saved AHB4 address phase and error response state.
    logic signed [31:0] pending;
    word_t address;
    logic signed [31:0] wr;
    logic signed [31:0] size;
    logic signed [31:0] error_phase;
  } state_t;

  // Return the read payload and decode status together.
  typedef struct packed {
    word_t data;
    int err;
  } result_t;

  // One pending word update per port, qualified by its byte mask.
  typedef struct packed {
    // Index of the addressed word within the memory window.
    int index;
    int mask;
    word_t data;
  } write_t;

  // Collect pending writes for the shared memory process.
  write_t requests[0:PORTS-1];

  // Initialize storage once. Bus reset clears transactions and preserves RAM.
  ram_t ram;
  // Clear each memory word once at time zero.
  initial begin : p_initialize_memory
    for (int index = 0; index < DEPTH_WORDS; index++) ram[index] = '0;
  end


  // Convert an integer to the memory word representation.
  function automatic word_t word(input int n);
    return word_t'(n);
  endfunction

  // Shift a word left by the requested bit count.
  function automatic word_t shl(input word_t v,  // Source word.
                                input int n);  // Number of bit positions to shift.
    return v << n;
  endfunction

  // Construct a power of two using a 32-bit shift.
  function automatic int pow2(input int n);
    return 32'd1 << n;
  endfunction

  // Extract an unsigned field by position and width.
  function automatic int field(input word_t v,  // Source word.
                               input int lo,  // Index of the least significant field bit.
                               input int width);  // Number of bits to extract.
    return int'((v >> lo) & ((32'h1 << width) - 1));
  endfunction

  // Return one bit of the integer as zero or one.
  function automatic int bitval(input int n,  // Integer operand.
                                input int k);  // Zero-based bit position.
    return (n >> k) & 1;
  endfunction

  // Test whether the specified bit is set.
  function automatic bit has(input int n,  // Integer operand.
                             input int k);  // Zero-based bit position.
    return bitval(n, k) == 1;
  endfunction

  // Expand lane enables to a bit mask for the full data word.
  function automatic word_t byte_mask(input int m);
    // Accumulate the enabled byte lanes in a word mask.
    word_t v;
    v = word(0);
    for (int k = 0; k < 4; k++) begin
      if (has(m, k)) begin
        v = (v | shl(word(255), (8 * k)));
      end
    end
    return v;
  endfunction

  // Intersect the two integer bit masks.
  function automatic int iand(input int a,  // Left bitwise operand.
                              input int b);  // Right bitwise operand.
    return a & b;
  endfunction

  // Decode enabled byte lanes and reject unaligned transfer sizes.
  function automatic int lanes(input word_t addr,  // Byte address with the lane offset in its low bits.
                               input int size);  // Transfer size encoding.
    // Byte offset and transfer length within the word.
    int lo;
    int n;
    if (((size < 0) || (size > 2))) begin
      return 0;
    end
    lo = field(addr, 0, 2);
    n  = pow2(size);
    if ((iand(lo, (n - 1)) != 0)) begin
      return 0;
    end
    return ((pow2(n) - 1) * pow2(lo));
  endfunction

  // Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
  // The base-address check prevents address-space wrap in the decoded window.
  function automatic int decode(input word_t addr);
    // Byte offset relative to the configured base address.
    word_t delta;
    delta = addr - BASE_ADDR;
    if (delta >= word(WINDOW_SIZE)) return -1;
    return int'(delta >> 2);
  endfunction

  // Service one read or stage one byte-enabled write for the calling port.
  // The bus adapter separately checks protocol-specific alignment and strobes.
  task automatic access_ram(inout state_t s,  // Port state updated with a pending write.
                            const ref ram_t CONTENTS,  // Read-only view of the memory array.
                            input word_t addr,  // Address of the transfer.
                            input int wr,  // Nonzero for a write.
                            input word_t data,  // Transfer payload.
                            input int mask,  // Enabled byte lanes.
                            output result_t result);  // Read data and access status.
    // Index of the addressed word within the memory window.
    int index;
    result = '{data: '0, err: RESP_OKAY};
    index  = decode(addr);
    if (index < 0) result.err = RESP_DECERR;
    else if (wr == 0) result.data = CONTENTS[index] & byte_mask(mask);
    else begin
      s.write_index = index;
      s.write_mask  = mask;
      s.write_data  = data;
    end
  endtask

  // Clear the pending transaction and write request.
  function automatic state_t reset_state();
    return '0;
  endfunction


  // Validate the complete RAM window.
  initial begin : p_check_parameters
    a_port_count :
    assert (PORTS > 0)
    else $fatal(1, "PORTS must be positive");
    a_window_length :
    assert (DEPTH_WORDS >= 1 && DEPTH_WORDS <= 536870911)
    else $fatal(1, "DEPTH_WORDS must fit a positive byte-window length");
    a_word_alignment :
    assert (BASE_ADDR[1:0] == 2'b00)
    else $fatal(1, "BASE_ADDR must be word aligned");
    a_address_range :
    assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'h100000000)
    else $fatal(1, "RAM window exceeds the address space");
  end

  // Commit writes together. On a byte collision, the lowest port index wins.
  // Writes to different bytes of a word are merged, including across ports.
  always_ff @(posedge hclk) begin : p_memory_write
    if (hresetn == 1'b1) begin
      for (int p = PORTS - 1; p >= 0; p--) begin
        for (int lane = 0; lane < 4; lane++) begin
          if (has(requests[p].mask, lane)) ram[requests[p].index][8*lane+:8] <= requests[p].data[8*lane+:8];
        end
      end
    end
  end

  // Each port has independent bus protocol state and at most one write request.
  for (genvar port_id = 0; port_id < PORTS; port_id++) begin : gen_bus_port
    // Current and next transaction state for this port.
    state_t q;
    state_t next_state;

    assign requests[port_id] = '{
        index: next_state.write_index,
        mask: next_state.write_mask,
        data: next_state.write_data
      };

    // Drive bus outputs and compute the next state from the current clock cycle.
    always_comb begin : p_next_logic
      // Work on a local copy of the adapter state for this cycle.
      state_t  s;
      // Capture read data and error status from a memory access.
      result_t res;
      state_t  trial;
      int      mask;
      int      p_hresetn;
      int      p_hsel;
      word_t   p_haddr;
      int      p_htrans;
      int      p_hwrite;
      int      p_hsize;
      int      p_hburst;
      int      p_hprot;
      int      p_hmastlock;
      word_t   p_hwdata;
      int      p_hready;
      word_t   p_hrdata;
      int      p_hreadyout;
      int      p_hresp;

      p_hresetn    = int'(hresetn);
      p_hsel       = int'(hsel[port_id]);
      p_haddr      = haddr[port_id];
      p_htrans     = int'(htrans[port_id]);
      p_hwrite     = int'(hwrite[port_id]);
      p_hsize      = int'(hsize[port_id]);
      p_hburst     = int'(hburst[port_id]);
      p_hprot      = int'(hprot[port_id]);
      p_hmastlock  = int'(hmastlock[port_id]);
      p_hwdata     = hwdata[port_id];
      p_hready     = int'(hready[port_id]);
      p_hrdata     = word(0);
      p_hreadyout  = 0;
      p_hresp      = 0;
      s            = q;
      s.write_mask = 0;
      res.data     = word(0);
      res.err      = RESP_OKAY;
      if ((p_hresetn == 0)) begin
        s = reset_state();
      end else begin

        // The address phase is pipelined; write data belongs to the saved address phase.
        // The master generates burst addresses; protection and lock arbitration are external.
        p_hreadyout = 1;
        if ((s.pending == 1)) begin
          // Complete the second cycle of the AHB4 error response.
          if ((s.error_phase == 1)) begin
            p_hresp = 1;
            if ((p_hready == 1)) begin
              s.pending     = 0;
              s.error_phase = 0;
            end
          end else begin
            // Stage register side effects until HREADY completes the data phase.
            trial    = s;
            mask     = lanes(s.address, s.size);
            res.err  = RESP_SLVERR;
            res.data = word(0);
            if ((mask != 0)) begin
              access_ram(trial, ram, s.address, s.wr, p_hwdata, mask, res);
            end
            if ((res.err != RESP_OKAY)) begin
              p_hresp       = 1;
              p_hreadyout   = 0;
              s.error_phase = 1;
            end else begin
              p_hrdata = res.data;
              if ((p_hready == 1)) begin
                s         = trial;
                s.pending = 0;
              end
            end
          end
        end

        // Capture the next selected NONSEQ or SEQ address phase.
        if (((p_hready == 1) && (p_hreadyout == 1) && (p_hsel == 1) && (p_htrans >= HTRANS_NONSEQ))) begin
          s.pending     = 1;
          s.address     = p_haddr;
          s.wr          = p_hwrite;
          s.size        = p_hsize;
          s.error_phase = 0;
        end
      end

      // Publish the updated state and interface outputs.
      next_state         = s;
      hrdata[port_id]    = p_hrdata;
      hreadyout[port_id] = (p_hreadyout != 0);
      hresp[port_id]     = (p_hresp != 0);
    end

    // Commit the next state on the clock edge and apply the interface reset.
    always_ff @(posedge hclk or negedge hresetn) begin : p_register_state
      if (hresetn == 1'b0) q <= reset_state();
      else q <= next_state;
    end
  end
endmodule
