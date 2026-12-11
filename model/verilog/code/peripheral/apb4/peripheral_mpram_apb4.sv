// Multi-port static RAM model on APB4.
// Byte addresses are relative to BASE_ADDR. Each memory word holds four bytes.
// All ports share the clock, reset, and byte-addressed memory window.
// Port zero occupies the least significant bits of every bus signal.
// Read outputs sample the old word when a write completes on the same edge.

module peripheral_mpram_apb4 #(
    parameter int PORTS               = 2,
    parameter int DEPTH_WORDS         = 256,
    parameter logic [31:0] BASE_ADDR = 32'h00000000
) (
    input logic pclk,
    input logic presetn,

    // APB4 bus interface.
    input logic [PORTS-1:0] psel,
    input logic [PORTS-1:0] penable,
    input logic [PORTS-1:0][31:0] paddr,
    input logic [PORTS-1:0] pwrite,
    input logic [PORTS-1:0][2:0] pprot,
    input logic [PORTS-1:0][31:0] pwdata,
    input logic [PORTS-1:0][3:0] pstrb,
    output logic [PORTS-1:0][31:0] prdata,
    output logic [PORTS-1:0] pready,
    output logic [PORTS-1:0] pslverr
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
        // Saved APB4 setup phase and byte strobes.
        logic signed [31:0] setup;
        word_t address;
        logic signed [31:0] wr;
        word_t value;
        logic signed [31:0] mask;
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
    end

    // Commit writes together. On a byte collision, the lowest port index wins.
    // Writes to different bytes of a word are merged, including across ports.
    always_ff @(posedge pclk) begin : memory_write
        if (presetn == 1'b1) begin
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
            int p_presetn;
            int p_psel;
            int p_penable;
            word_t p_paddr;
            int p_pwrite;
            int p_pprot;
            word_t p_pwdata;
            int p_pstrb;
            word_t p_prdata;
            int p_pready;
            int p_pslverr;

            p_presetn = int'(presetn);
            p_psel = int'(psel[port_id]);
            p_penable = int'(penable[port_id]);
            p_paddr = paddr[port_id];
            p_pwrite = int'(pwrite[port_id]);
            p_pprot = int'(pprot[port_id]);
            p_pwdata = pwdata[port_id];
            p_pstrb = int'(pstrb[port_id]);
            p_prdata = word(0);
            p_pready = 0;
            p_pslverr = 0;
            s = q;
            s.write_mask = 0;
            res.data = word(0);
            res.err = RESP_OKAY;
            if ((p_presetn == 0)) begin
                s = reset_state();
            end else begin

                // Capture SETUP and commit only in the ACCESS phase.
                // PPROT is accepted without enforcing an access policy.
                if ((p_psel == 0)) begin
                    s.setup = 0;
                end else begin
                    if ((p_penable == 0)) begin
                        s.setup = 1;
                        s.address = p_paddr;
                        s.wr = p_pwrite;
                        s.value = p_pwdata;
                        s.mask = p_pstrb;
                    end else begin
                        // Complete ACCESS from the saved SETUP values and return any access error.
                        p_pready = 1;
                        if (((s.setup == 0) || (lanes(s.address, 2) == 0))) begin
                            p_pslverr = 1;
                        end else begin
                            mask = s.mask;
                            if ((s.wr == 0)) begin
                                mask = 15;
                            end
                            access_ram(s, ram, s.address, s.wr, s.value, mask, res);
                            p_prdata = res.data;
                            if ((res.err != RESP_OKAY)) begin
                                p_pslverr = 1;
                            end
                        end
                        s.setup = 0;
                    end
                end
            end

            // Publish the updated state and interface outputs.
            next_state = s;
            prdata[port_id] = p_prdata;
            pready[port_id] = (p_pready != 0);
            pslverr[port_id] = (p_pslverr != 0);
        end

        // Commit the next state on the clock edge and apply the interface reset.
        always_ff @(posedge pclk or negedge presetn) begin
            if (presetn == 1'b0)
                q <= reset_state();
            else
                q <= next_state;
        end
    end
endmodule
