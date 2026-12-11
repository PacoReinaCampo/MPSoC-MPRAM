// Multi-port static RAM model on TileLink UL.
// Byte addresses are relative to BASE_ADDR. Each memory word holds four bytes.
// All ports share the clock, reset, and byte-addressed memory window.
// Port zero occupies the least significant bits of every bus signal.
// Read outputs sample the old word when a write completes on the same edge.

module peripheral_mpram_tl #(
    parameter int PORTS               = 2,
    parameter int DEPTH_WORDS         = 256,
    parameter int SOURCE_WIDTH       = 4,
    parameter logic [31:0] BASE_ADDR = 32'h00000000
) (
    input logic clk,
    input logic rst,

    // TileLink request channel (A).
    input logic [PORTS-1:0] a_valid,
    output logic [PORTS-1:0] a_ready,
    input logic [PORTS-1:0][2:0] a_opcode,
    input logic [PORTS-1:0][2:0] a_param,
    input logic [PORTS-1:0][2:0] a_size,
    input logic [PORTS-1:0][SOURCE_WIDTH - 1:0] a_source,
    input logic [PORTS-1:0][31:0] a_address,
    input logic [PORTS-1:0][3:0] a_mask,
    input logic [PORTS-1:0][31:0] a_data,
    input logic [PORTS-1:0] a_corrupt,

    // TileLink response channel (D).
    output logic [PORTS-1:0] d_valid,
    input logic [PORTS-1:0] d_ready,
    output logic [PORTS-1:0][2:0] d_opcode,
    output logic [PORTS-1:0][1:0] d_param,
    output logic [PORTS-1:0][2:0] d_size,
    output logic [PORTS-1:0][SOURCE_WIDTH - 1:0] d_source,
    output logic [PORTS-1:0] d_sink,
    output logic [PORTS-1:0] d_denied,
    output logic [PORTS-1:0][31:0] d_data,
    output logic [PORTS-1:0] d_corrupt
);
    typedef logic [31:0] word_t;
    typedef word_t ram_t [0:DEPTH_WORDS-1];
    localparam int WINDOW_SIZE = DEPTH_WORDS * 4;

    localparam int RESP_OKAY   = 0;
    localparam int RESP_SLVERR = 2;
    localparam int RESP_DECERR = 3;

    typedef struct packed {
        // One staged write. A bus adapter commits it only when the transfer completes.
        int write_index;
        int write_mask;
        word_t write_data;

        // Transaction state for the bus interface.
        // Buffered TileLink D-channel response.
        logic signed [31:0] d_pending;
        logic signed [31:0] d_op;
        logic signed [31:0] d_sz;
        logic signed [31:0] d_src;
        logic signed [31:0] d_error;
        word_t d_value;
        logic signed [31:0] d_bad;
    } state_t;

    typedef struct packed {
        word_t data;
        int err;
    } result_t;

    // Initialize storage once. Bus reset clears transactions and preserves RAM.
    ram_t ram;
    initial begin
        for (int index = 0; index < DEPTH_WORDS; index++)
            ram[index] = '0;
    end

    // Bus protocol encodings.
    localparam int TL_PUT_FULL        = 0;
    localparam int TL_PUT_PARTIAL     = 1;
    localparam int TL_GET             = 4;
    localparam int TL_ACCESS_ACK      = 0;
    localparam int TL_ACCESS_ACK_DATA = 1;

    function automatic word_t word(input int n);
        return word_t'(n);
    endfunction

    function automatic word_t shl(input word_t v, input int n);
        return v << n;
    endfunction

    function automatic int pow2(input int n);
        return 32'd1 << n;
    endfunction

    function automatic int field(input word_t v, input int lo, input int width);
        return int'((v >> lo) & ((32'h1 << width) - 1));
    endfunction

    function automatic int bitval(input int n, input int k);
        return (n >> k) & 1;
    endfunction

    function automatic bit has(input int n, input int k);
        return bitval(n, k) == 1;
    endfunction

    function automatic word_t byte_mask(input int m);
        word_t v;
        v = word(0);
        for (int k = 0; k < 4; k++) begin
            if (has(m, k)) begin
                v = (v | shl(word(255), (8 * k)));
            end
        end
        return v;
    endfunction

    function automatic int iand(input int a, b);
        return a & b;
    endfunction

    function automatic int lanes(input word_t addr, input int size);
        int lo;
        int n;
        if (((size < 0) || (size > 2))) begin
            return 0;
        end
        lo = field(addr, 0, 2);
        n = pow2(size);
        if ((iand(lo, (n - 1)) != 0)) begin
            return 0;
        end
        return ((pow2(n) - 1) * pow2(lo));
    endfunction

    // Decode byte addresses inside the exact memory window, even for a non-power-of-two depth.
    // The base-address check prevents address-space wrap in the decoded window.
    function automatic int decode(input word_t addr);
        word_t delta;
        delta = addr - BASE_ADDR;
        if (delta >= word(WINDOW_SIZE))
            return -1;
        return int'(delta >> 2);
    endfunction

    // Service one read or stage one byte-enabled write for the calling port.
    // The bus adapter separately checks protocol-specific alignment and strobes.
    task automatic access_ram(
        inout state_t s,
        const ref ram_t contents,
        input word_t addr,
        input int wr,
        input word_t data,
        input int mask,
        output result_t result
    );
        int index;
        result = '{data: '0, err: RESP_OKAY};
        index = decode(addr);
        if (index < 0)
            result.err = RESP_DECERR;
        else if (wr == 0)
            result.data = contents[index] & byte_mask(mask);
        else begin
            s.write_index = index;
            s.write_mask  = mask;
            s.write_data  = data;
        end
    endtask

    function automatic state_t reset_state();
        return '0;
    endfunction

    typedef struct packed {
        int index;
        int mask;
        word_t data;
    } write_t;
    write_t requests [0:PORTS-1];

    // Validate the complete RAM window.
    initial begin
        assert (PORTS > 0)
            else $fatal(1, "PORTS must be positive");
        assert (DEPTH_WORDS >= 1 && DEPTH_WORDS <= 536870911)
            else $fatal(1, "DEPTH_WORDS must fit a positive byte-window length");
        assert (BASE_ADDR[1:0] == 2'b00)
            else $fatal(1, "BASE_ADDR must be word aligned");
        assert (33'(BASE_ADDR) + 33'(WINDOW_SIZE) <= 33'h100000000)
            else $fatal(1, "RAM window exceeds the address space");
        assert (SOURCE_WIDTH >= 1 && SOURCE_WIDTH <= 16)
            else $fatal(1, "SOURCE_WIDTH must be between 1 and 16");
    end

    // Commit writes together. On a byte collision, the lowest port index wins.
    // Writes to different bytes of a word are merged, including across ports.
    always_ff @(posedge clk) begin : memory_write
        if (rst == 1'b0) begin
            for (int p = PORTS - 1; p >= 0; p--) begin
                for (int lane = 0; lane < 4; lane++) begin
                    if (has(requests[p].mask, lane))
                        ram[requests[p].index][8 * lane +: 8] <= requests[p].data[8 * lane +: 8];
                end
            end
        end
    end

    // Each port has independent bus protocol state and at most one write request.
    for (genvar port_id = 0; port_id < PORTS; port_id++) begin : bus_port
        state_t q, next_state;

        assign requests[port_id] = '{index: next_state.write_index,
                                      mask: next_state.write_mask, data: next_state.write_data};

        // Drive bus outputs and compute the next state from the current clock cycle.
        always_comb begin : next_logic
            state_t s;
            result_t res;
            int mask;
            bit valid;
            int p_rst;
            int p_a_valid;
            int p_a_ready;
            int p_a_opcode;
            int p_a_param;
            int p_a_size;
            int p_a_source;
            word_t p_a_address;
            int p_a_mask;
            word_t p_a_data;
            int p_a_corrupt;
            int p_d_valid;
            int p_d_ready;
            int p_d_opcode;
            int p_d_param;
            int p_d_size;
            int p_d_source;
            int p_d_sink;
            int p_d_denied;
            word_t p_d_data;
            int p_d_corrupt;

            p_rst = int'(rst);
            p_a_valid = int'(a_valid[port_id]);
            p_a_ready = 0;
            p_a_opcode = int'(a_opcode[port_id]);
            p_a_param = int'(a_param[port_id]);
            p_a_size = int'(a_size[port_id]);
            p_a_source = int'(a_source[port_id]);
            p_a_address = a_address[port_id];
            p_a_mask = int'(a_mask[port_id]);
            p_a_data = a_data[port_id];
            p_a_corrupt = int'(a_corrupt[port_id]);
            p_d_valid = 0;
            p_d_ready = int'(d_ready[port_id]);
            p_d_opcode = 0;
            p_d_param = 0;
            p_d_size = 0;
            p_d_source = 0;
            p_d_sink = 0;
            p_d_denied = 0;
            p_d_data = word(0);
            p_d_corrupt = 0;
            s = q;
            s.write_mask = 0;
            res.data = word(0);
            res.err = RESP_OKAY;
            if ((p_rst == 1)) begin
                s = reset_state();
            end else begin

                // Buffer one D-channel response and keep it stable under backpressure.
                if ((s.d_pending == 0)) begin
                    p_a_ready = 1;
                end
                p_d_valid = s.d_pending;
                p_d_opcode = s.d_op;
                p_d_size = s.d_sz;
                p_d_source = s.d_src;
                p_d_denied = s.d_error;
                p_d_data = s.d_value;
                p_d_corrupt = s.d_bad;
                if (((p_d_valid == 1) && (p_d_ready == 1))) begin
                    s.d_pending = 0;
                end

                // Check request opcode, size, alignment, byte mask, and integrity before access.
                if (((p_a_valid == 1) && (p_a_ready == 1))) begin
                    mask = lanes(p_a_address, p_a_size);
                    valid = ((mask != 0) && (p_a_param == 0) && (p_a_corrupt == 0));
                    s.d_op = TL_ACCESS_ACK;
                    if ((p_a_opcode == TL_GET)) begin
                        s.d_op = TL_ACCESS_ACK_DATA;
                    end
                    if (((p_a_opcode == TL_GET) || (p_a_opcode == TL_PUT_FULL))) begin
                        if ((p_a_mask != mask)) begin
                            valid = 1'b0;
                        end
                    end else begin
                        if ((p_a_opcode == TL_PUT_PARTIAL)) begin
                            if ((iand(p_a_mask, (15 - mask)) != 0)) begin
                                valid = 1'b0;
                            end
                        end else begin
                            valid = 1'b0;
                        end
                    end
                    res.err = RESP_SLVERR;
                    res.data = word(0);
                    if (valid) begin
                        if ((p_a_opcode == TL_GET)) begin
                            access_ram(s, ram, p_a_address, 0, word(0), mask, res);
                        end else begin
                            access_ram(s, ram, p_a_address, 1, p_a_data, p_a_mask, res);
                        end
                    end

                    // Save the response and mark failed GET data as corrupt.
                    s.d_pending = 1;
                    s.d_sz = p_a_size;
                    s.d_src = p_a_source;
                    s.d_value = res.data;
                    s.d_error = 0;
                    s.d_bad = 0;
                    if ((res.err != RESP_OKAY)) begin
                        s.d_error = 1;
                        if ((p_a_opcode == TL_GET)) begin
                            s.d_bad = 1;
                        end
                    end
                end
            end

            // Publish the updated state and interface outputs.
            next_state = s;
            a_ready[port_id] = (p_a_ready != 0);
            d_valid[port_id] = (p_d_valid != 0);
            d_opcode[port_id] = p_d_opcode[3 - 1:0];
            d_param[port_id] = p_d_param[2 - 1:0];
            d_size[port_id] = p_d_size[3 - 1:0];
            d_source[port_id] = p_d_source[SOURCE_WIDTH - 1:0];
            d_sink[port_id] = (p_d_sink != 0);
            d_denied[port_id] = (p_d_denied != 0);
            d_data[port_id] = p_d_data;
            d_corrupt[port_id] = (p_d_corrupt != 0);
        end

        // Commit the next state on the clock edge and apply the interface reset.
        always_ff @(posedge clk or posedge rst) begin
            if (rst == 1'b1)
                q <= reset_state();
            else
                q <= next_state;
        end
    end
endmodule
