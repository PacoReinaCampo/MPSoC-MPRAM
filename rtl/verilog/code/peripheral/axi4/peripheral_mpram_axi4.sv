////////////////////////////////////////////////////////////////////////////////
//                                            __ _      _     _               //
//                                           / _(_)    | |   | |              //
//                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              //
//               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              //
//              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              //
//               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              //
//                  | |                                                       //
//                  |_|                                                       //
//                                                                            //
//                                                                            //
//              MPSoC-RISCV CPU                                               //
//              Multi Port SRAM                                               //
//              AMBA4 AXI-Lite Bus Interface                                  //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2019 by the author(s)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

module peripheral_mpram_axi4 #(
  parameter AXI_ID_WIDTH   = 10,
  parameter AXI_ADDR_WIDTH = 64,
  parameter AXI_DATA_WIDTH = 64,
  parameter AXI_STRB_WIDTH = 8,
  parameter AXI_USER_WIDTH = 10,
  parameter MEM_ABITS      = 10,
  parameter CORES_PER_TILE = 8
) (
  input logic clk_i,  // Clock
  input logic rst_ni, // Asynchronous reset active low

  input  logic [CORES_PER_TILE-1:0][AXI_ID_WIDTH  -1:0] axi_aw_id,
  input  logic [CORES_PER_TILE-1:0][AXI_ADDR_WIDTH-1:0] axi_aw_addr,
  input  logic [CORES_PER_TILE-1:0][               7:0] axi_aw_len,
  input  logic [CORES_PER_TILE-1:0][               2:0] axi_aw_size,
  input  logic [CORES_PER_TILE-1:0][               1:0] axi_aw_burst,
  input  logic [CORES_PER_TILE-1:0]                     axi_aw_lock,
  input  logic [CORES_PER_TILE-1:0][               3:0] axi_aw_cache,
  input  logic [CORES_PER_TILE-1:0][               2:0] axi_aw_prot,
  input  logic [CORES_PER_TILE-1:0][               3:0] axi_aw_qos,
  input  logic [CORES_PER_TILE-1:0][               3:0] axi_aw_region,
  input  logic [CORES_PER_TILE-1:0][AXI_USER_WIDTH-1:0] axi_aw_user,
  input  logic [CORES_PER_TILE-1:0]                     axi_aw_valid,
  output logic [CORES_PER_TILE-1:0]                     axi_aw_ready,

  input  logic [CORES_PER_TILE-1:0][AXI_ID_WIDTH  -1:0] axi_ar_id,
  input  logic [CORES_PER_TILE-1:0][AXI_ADDR_WIDTH-1:0] axi_ar_addr,
  input  logic [CORES_PER_TILE-1:0][               7:0] axi_ar_len,
  input  logic [CORES_PER_TILE-1:0][               2:0] axi_ar_size,
  input  logic [CORES_PER_TILE-1:0][               1:0] axi_ar_burst,
  input  logic [CORES_PER_TILE-1:0]                     axi_ar_lock,
  input  logic [CORES_PER_TILE-1:0][               3:0] axi_ar_cache,
  input  logic [CORES_PER_TILE-1:0][               2:0] axi_ar_prot,
  input  logic [CORES_PER_TILE-1:0][               3:0] axi_ar_qos,
  input  logic [CORES_PER_TILE-1:0][               3:0] axi_ar_region,
  input  logic [CORES_PER_TILE-1:0][AXI_USER_WIDTH-1:0] axi_ar_user,
  input  logic [CORES_PER_TILE-1:0]                     axi_ar_valid,
  output logic [CORES_PER_TILE-1:0]                     axi_ar_ready,

  input  logic [CORES_PER_TILE-1:0][AXI_DATA_WIDTH-1:0] axi_w_data,
  input  logic [CORES_PER_TILE-1:0][AXI_STRB_WIDTH-1:0] axi_w_strb,
  input  logic [CORES_PER_TILE-1:0]                     axi_w_last,
  input  logic [CORES_PER_TILE-1:0][AXI_USER_WIDTH-1:0] axi_w_user,
  input  logic [CORES_PER_TILE-1:0]                     axi_w_valid,
  output logic [CORES_PER_TILE-1:0]                     axi_w_ready,

  output logic [CORES_PER_TILE-1:0][AXI_ID_WIDTH  -1:0] axi_r_id,
  output logic [CORES_PER_TILE-1:0][AXI_DATA_WIDTH-1:0] axi_r_data,
  output logic [CORES_PER_TILE-1:0][               1:0] axi_r_resp,
  output logic [CORES_PER_TILE-1:0]                     axi_r_last,
  output logic [CORES_PER_TILE-1:0][AXI_USER_WIDTH-1:0] axi_r_user,
  output logic [CORES_PER_TILE-1:0]                     axi_r_valid,
  input  logic [CORES_PER_TILE-1:0]                     axi_r_ready,

  output logic [CORES_PER_TILE-1:0][AXI_ID_WIDTH  -1:0] axi_b_id,
  output logic [CORES_PER_TILE-1:0][               1:0] axi_b_resp,
  output logic [CORES_PER_TILE-1:0][AXI_USER_WIDTH-1:0] axi_b_user,
  output logic [CORES_PER_TILE-1:0]                     axi_b_valid,
  input  logic [CORES_PER_TILE-1:0]                     axi_b_ready
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants & Types
  //////////////////////////////////////////////////////////////////////////////

  // AXI has the following rules governing the use of bursts:
  // - for wrapping bursts, the burst length must be 2, 4, 8, or 16
  // - a burst must not cross a 4KB address boundary
  // - early termination of bursts is not supported.
  localparam [1:0] FIXED = 2'b00;
  localparam [1:0] INCR  = 2'b01;
  localparam [1:0] WRAP  = 2'b10;

  localparam LOG_NR_BYTES = $clog2(AXI_DATA_WIDTH / 8);

  typedef struct packed {
    logic [AXI_ID_WIDTH  -1:0] id;
    logic [AXI_ADDR_WIDTH-1:0] addr;
    logic [               7:0] len;
    logic [               2:0] size;
    logic [               1:0] burst;
  } ax_req_t;

  typedef enum logic [2:0] {
    IDLE,
    READ,
    WRITE,
    SEND_B,
    WAIT_WVALID
  } state_t;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  function automatic logic [AXI_ADDR_WIDTH-1:0] get_wrap_boundary(
    input logic [AXI_ADDR_WIDTH-1:0] unaligned_address,
    input logic [               7:0] len
  );
    logic [AXI_ADDR_WIDTH-1:0] warp_address;
    warp_address = '0;
    // for wrapping transfers ax_len can only be of size 1, 3, 7 or 15
    if (len == 8'd1) begin
      warp_address[AXI_ADDR_WIDTH-1:1+LOG_NR_BYTES] = unaligned_address[AXI_ADDR_WIDTH-1:1+LOG_NR_BYTES];
    end else if (len == 8'd3) begin
      warp_address[AXI_ADDR_WIDTH-1:2+LOG_NR_BYTES] = unaligned_address[AXI_ADDR_WIDTH-1:2+LOG_NR_BYTES];
    end else if (len == 8'd7) begin
      warp_address[AXI_ADDR_WIDTH-1:3+LOG_NR_BYTES] = unaligned_address[AXI_ADDR_WIDTH-1:3+LOG_NR_BYTES];
    end else if (len == 8'd15) begin
      warp_address[AXI_ADDR_WIDTH-1:4+LOG_NR_BYTES] = unaligned_address[AXI_ADDR_WIDTH-1:4+LOG_NR_BYTES];
    end

    return warp_address;
  endfunction

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  genvar t;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (t = 0; t < CORES_PER_TILE; t = t + 1) begin : gen_port
      state_t state_d, state_q;
      ax_req_t ax_req_d, ax_req_q;
      logic [AXI_ADDR_WIDTH-1:0] req_addr_d, req_addr_q;
      logic [               7:0] cnt_d, cnt_q;

      logic [AXI_ADDR_WIDTH-1:0] aligned_address;
      logic [AXI_ADDR_WIDTH-1:0] wrap_boundary;
      logic [AXI_ADDR_WIDTH-1:0] upper_wrap_boundary;
      logic [AXI_ADDR_WIDTH-1:0] cons_addr;

      logic                        req_int;
      logic                        we_int;
      logic [AXI_DATA_WIDTH/8-1:0] be_int;
      logic [AXI_ADDR_WIDTH  -1:0] addr_int;
      logic [AXI_DATA_WIDTH  -1:0] data_i_int;
      logic [AXI_DATA_WIDTH  -1:0] data_o_int;

      logic                        aw_ready_int;
      logic                        ar_ready_int;
      logic                        w_ready_int;
      logic [AXI_ID_WIDTH    -1:0] r_id_int;
      logic [AXI_DATA_WIDTH  -1:0] r_data_int;
      logic [                 1:0] r_resp_int;
      logic                        r_last_int;
      logic [AXI_USER_WIDTH  -1:0] r_user_int;
      logic                        r_valid_int;
      logic [AXI_ID_WIDTH    -1:0] b_id_int;
      logic [                 1:0] b_resp_int;
      logic [AXI_USER_WIDTH  -1:0] b_user_int;
      logic                        b_valid_int;

      logic [AXI_ID_WIDTH  -1:0] aw_id_int;
      logic [AXI_ADDR_WIDTH-1:0] aw_addr_int;
      logic [               7:0] aw_len_int;
      logic [               2:0] aw_size_int;
      logic [               1:0] aw_burst_int;
      logic                      aw_valid_int;
      logic [AXI_ID_WIDTH  -1:0] ar_id_int;
      logic [AXI_ADDR_WIDTH-1:0] ar_addr_int;
      logic [               7:0] ar_len_int;
      logic [               2:0] ar_size_int;
      logic [               1:0] ar_burst_int;
      logic                      ar_valid_int;
      logic [AXI_DATA_WIDTH-1:0] w_data_int;
      logic [AXI_STRB_WIDTH-1:0] w_strb_int;
      logic                      w_last_int;
      logic                      w_valid_int;
      logic                      r_ready_int;
      logic                      b_ready_int;

      assign aw_id_int    = axi_aw_id[t];
      assign aw_addr_int  = axi_aw_addr[t];
      assign aw_len_int   = axi_aw_len[t];
      assign aw_size_int  = axi_aw_size[t];
      assign aw_burst_int = axi_aw_burst[t];
      assign aw_valid_int = axi_aw_valid[t];
      assign ar_id_int    = axi_ar_id[t];
      assign ar_addr_int  = axi_ar_addr[t];
      assign ar_len_int   = axi_ar_len[t];
      assign ar_size_int  = axi_ar_size[t];
      assign ar_burst_int = axi_ar_burst[t];
      assign ar_valid_int = axi_ar_valid[t];
      assign w_data_int   = axi_w_data[t];
      assign w_strb_int   = axi_w_strb[t];
      assign w_last_int   = axi_w_last[t];
      assign w_valid_int  = axi_w_valid[t];
      assign r_ready_int  = axi_r_ready[t];
      assign b_ready_int  = axi_b_ready[t];

      always_comb begin
        // address generation
        aligned_address     = {ax_req_q.addr[AXI_ADDR_WIDTH-1:LOG_NR_BYTES], {LOG_NR_BYTES{1'b0}}};
        wrap_boundary       = get_wrap_boundary(ax_req_q.addr, ax_req_q.len);
        // this will overflow
        upper_wrap_boundary = wrap_boundary + ((ax_req_q.len + 1) << LOG_NR_BYTES);
        // calculate consecutive address
        cons_addr           = aligned_address + (cnt_q << LOG_NR_BYTES);

        // Transaction attributes
        // default assignments
        state_d             = state_q;
        ax_req_d            = ax_req_q;
        req_addr_d          = req_addr_q;
        cnt_d               = cnt_q;
        // Memory default assignments
        data_o_int          = w_data_int;
        be_int              = w_strb_int[AXI_DATA_WIDTH/8-1:0];
        we_int              = 1'b0;
        req_int             = 1'b0;
        addr_int            = '0;
        // AXI assignments
        // request
        aw_ready_int        = 1'b0;
        ar_ready_int        = 1'b0;
        // read response channel
        r_valid_int         = 1'b0;
        r_data_int          = data_i_int;
        r_resp_int          = '0;
        r_last_int          = 1'b0;
        r_id_int            = ax_req_q.id;
        r_user_int          = '0;
        // slave write data channel
        w_ready_int         = 1'b0;
        // write response channel
        b_valid_int         = 1'b0;
        b_resp_int          = '0;
        b_id_int            = '0;
        b_user_int          = '0;

        case (state_q)
          IDLE: begin
            // Wait for a read or write
            // Read
            if (ar_valid_int) begin
              ar_ready_int = 1'b1;
              // sample ax
              ax_req_d     = {ar_id_int, ar_addr_int, ar_len_int, ar_size_int, ar_burst_int};
              state_d      = READ;
              // we can request the first address, this saves us time
              req_int      = 1'b1;
              addr_int     = ar_addr_int;
              // save the address
              req_addr_d   = ar_addr_int;
              // save the ar_len
              cnt_d        = 8'd1;
              // Write
            end else if (aw_valid_int) begin
              aw_ready_int = 1'b1;
              w_ready_int  = 1'b1;
              addr_int     = aw_addr_int;
              // sample ax
              ax_req_d     = {aw_id_int, aw_addr_int, aw_len_int, aw_size_int, aw_burst_int};
              // we've got our first w_valid so start the write process
              if (w_valid_int) begin
                req_int = 1'b1;
                we_int  = 1'b1;
                if (w_last_int) begin
                  state_d = SEND_B;
                end else begin
                  state_d = WRITE;
                end
                cnt_d   = 8'd1;
                // we still have to wait for the first w_valid to arrive
              end else begin
                state_d = WAIT_WVALID;
              end
            end
          end

          // ~> we are still missing a w_valid
          WAIT_WVALID: begin
            w_ready_int = 1'b1;
            addr_int    = ax_req_q.addr;
            // we can now make our first request
            if (w_valid_int) begin
              req_int = 1'b1;
              we_int  = 1'b1;
              if (w_last_int) begin
                state_d = SEND_B;
              end else begin
                state_d = WRITE;
              end
              cnt_d   = 8'd1;
            end
          end

          READ: begin
            // keep request to memory high
            req_int     = 1'b1;
            addr_int    = req_addr_q;
            // send the response
            r_valid_int = 1'b1;
            r_data_int  = data_i_int;
            r_id_int    = ax_req_q.id;
            r_last_int  = (cnt_q == (ax_req_q.len + 8'd1));

            // check that the master is ready, the slave must not wait on this
            if (r_ready_int) begin
              // Next address generation
              // handle the correct burst type
              case (ax_req_q.burst)
                FIXED, INCR: addr_int = cons_addr;
                WRAP: begin
                  // check if the address reached wrap boundary
                  if (cons_addr == upper_wrap_boundary) begin
                    addr_int = wrap_boundary;
                    // address wrapped beyond boundary
                  end else if (cons_addr > upper_wrap_boundary) begin
                    addr_int = ax_req_q.addr + ((cnt_q - ax_req_q.len) << LOG_NR_BYTES);
                    // we are still in the incremental regime
                  end else begin
                    addr_int = cons_addr;
                  end
                end
                default: addr_int = cons_addr;
              endcase
              // we need to change the address here for the upcoming request
              // we sent the last byte -> go back to idle
              if (r_last_int) begin
                state_d = IDLE;
                // we already got everything
                req_int = 1'b0;
              end
              // save the request address for the next cycle
              req_addr_d = addr_int;
              // increment beat counter as the master has consumed the read data
              cnt_d      = cnt_q + 8'd1;
            end
          end

          // ~> we already wrote the first word here
          WRITE: begin
            w_ready_int = 1'b1;

            // consume a word here
            if (w_valid_int) begin
              req_int = 1'b1;
              we_int  = 1'b1;
              // Next address generation
              // handle the correct burst type
              case (ax_req_q.burst)
                FIXED, INCR: addr_int = cons_addr;
                WRAP: begin
                  // check if the address reached wrap boundary
                  if (cons_addr == upper_wrap_boundary) begin
                    addr_int = wrap_boundary;
                    // address wrapped beyond boundary
                  end else if (cons_addr > upper_wrap_boundary) begin
                    addr_int = ax_req_q.addr + ((cnt_q - ax_req_q.len) << LOG_NR_BYTES);
                    // we are still in the incremental regime
                  end else begin
                    addr_int = cons_addr;
                  end
                end
                default: addr_int = cons_addr;
              endcase
              // save the request address for the next cycle
              req_addr_d = addr_int;
              // increment beat counter
              cnt_d      = cnt_q + 8'd1;

              if (w_last_int) begin
                state_d = SEND_B;
              end
            end
          end

          // ~> send a write acknowledge back
          SEND_B: begin
            b_valid_int = 1'b1;
            b_id_int    = ax_req_q.id;
            if (b_ready_int) begin
              state_d = IDLE;
            end
          end

          default: begin
            state_d = IDLE;
          end
        endcase
      end

      assign axi_aw_ready[t] = aw_ready_int;
      assign axi_ar_ready[t] = ar_ready_int;
      assign axi_w_ready[t]  = w_ready_int;
      assign axi_r_id[t]     = r_id_int;
      assign axi_r_data[t]   = r_data_int;
      assign axi_r_resp[t]   = r_resp_int;
      assign axi_r_last[t]   = r_last_int;
      assign axi_r_user[t]   = r_user_int;
      assign axi_r_valid[t]  = r_valid_int;
      assign axi_b_id[t]     = b_id_int;
      assign axi_b_resp[t]   = b_resp_int;
      assign axi_b_user[t]   = b_user_int;
      assign axi_b_valid[t]  = b_valid_int;

      // Registers
      always_ff @(posedge clk_i or negedge rst_ni) begin
        if (~rst_ni) begin
          state_q    <= IDLE;
          ax_req_q   <= '0;
          req_addr_q <= '0;
          cnt_q      <= '0;
        end else begin
          state_q    <= state_d;
          ax_req_q   <= ax_req_d;
          req_addr_q <= req_addr_d;
          cnt_q      <= cnt_d;
        end
      end

      peripheral_mpram_generic_axi4 #(
        .AXI_ADDR_WIDTH(MEM_ABITS),
        .AXI_DATA_WIDTH(AXI_DATA_WIDTH)
      ) mpram_generic_axi4 (
        .rst_ni(rst_ni),
        .clk_i (clk_i),

        .req_i(req_int),
        .we_i (we_int),

        .be_i(be_int),

        .addr_i(addr_int[MEM_ABITS+LOG_NR_BYTES-1:LOG_NR_BYTES]),
        .data_i(data_o_int),

        .data_o(data_i_int)
      );
    end
  endgenerate

endmodule  // peripheral_mpram_axi4
