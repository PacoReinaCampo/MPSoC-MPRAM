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
//              AMBA4 AHB-Lite Bus Interface                                  //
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

import peripheral_ahb4_pkg::*;

module peripheral_mpram_ahb4 #(  // Map AHB4 transactions onto a separate memory port for each core.
  parameter MEM_SIZE          = 256,        // Memory in Bytes
  parameter MEM_DEPTH         = 256,        // Memory depth
  // Bus byte-address width in bits.
  parameter PLEN              = 64,
  // Memory data word width in bits.
  parameter XLEN              = 64,
  parameter TECHNOLOGY        = "GENERIC",
  parameter REGISTERED_OUTPUT = "NO",

  // Number of independent memory ports.
  parameter CORES_PER_TILE = 8
) (
  // Asynchronously releases a stalled response when asserted low.
  input hreset_n,
  input hclk,

  // AHB Slave Interfaces (receive data from AHB Masters)
  // AHB Masters connect to these ports
  // Select, address and transfer attributes are indexed by core.
  input      [CORES_PER_TILE-1:0]           hsel,
  input      [CORES_PER_TILE-1:0][PLEN-1:0] haddr,
  input      [CORES_PER_TILE-1:0][XLEN-1:0] hwdata,
  // Read data returned for each selected core.
  output reg [CORES_PER_TILE-1:0][XLEN-1:0] hrdata,
  input      [CORES_PER_TILE-1:0]           hwrite,
  input      [CORES_PER_TILE-1:0][     2:0] hsize,
  input      [CORES_PER_TILE-1:0][     2:0] hburst,
  input      [CORES_PER_TILE-1:0][     3:0] hprot,
  input      [CORES_PER_TILE-1:0][     1:0] htrans,
  input      [CORES_PER_TILE-1:0]           hmastlock,
  output reg [CORES_PER_TILE-1:0]           hreadyout,
  input      [CORES_PER_TILE-1:0]           hready,
  output     [CORES_PER_TILE-1:0]           hresp
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  // Number of byte-enable lanes per memory word.
  localparam BE_SIZE = (XLEN + 7) / 8;

  // Convert the configured byte capacity to addressable words.
  localparam MEM_SIZE_DEPTH = 8 * MEM_SIZE / XLEN;
  localparam REAL_MEM_DEPTH = MEM_DEPTH > MEM_SIZE_DEPTH ? MEM_DEPTH : MEM_SIZE_DEPTH;
  // Word-address width used at the memory port.
  localparam MEM_ABITS = $clog2(REAL_MEM_DEPTH);
  localparam MEM_ABITS_LSB = $clog2(BE_SIZE);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  genvar t;

  // Registered per-core write enable for the AHB data phase.
  logic               we        [CORES_PER_TILE];
  logic [BE_SIZE-1:0] be        [CORES_PER_TILE];
  logic [PLEN   -1:0] waddr     [CORES_PER_TILE];
  logic               contention[CORES_PER_TILE];
  logic               ready     [CORES_PER_TILE];

  logic               mem_contention    [CORES_PER_TILE];
  logic               mem_contention_reg[CORES_PER_TILE];
  logic [XLEN   -1:0] mem_dout          [CORES_PER_TILE];
  logic [XLEN   -1:0] din_dly           [CORES_PER_TILE];
  logic [XLEN   -1:0] dout              [CORES_PER_TILE];

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  function [BE_SIZE-1:0] gen_be;
    input [2:0] hsize;
    input [PLEN-1:0] haddr;

    logic [127:0] full_be;
    logic [  6:0] haddr_masked;
    logic [  6:0] address_offset;

    // get number of active lanes for a 1024bit databus (max width) for this HSIZE
    case (hsize)
      HSIZE_B1024: full_be = 128'hffff_ffff_ffff_ffff_ffff_ffff_ffff_ffff;
      HSIZE_B512:  full_be = 128'h0000_0000_0000_0000_ffff_ffff_ffff_ffff;
      HSIZE_B256:  full_be = 128'h0000_0000_0000_0000_0000_0000_ffff_ffff;
      HSIZE_B128:  full_be = 128'h0000_0000_0000_0000_0000_0000_0000_ffff;
      HSIZE_DWORD: full_be = 128'h0000_0000_0000_0000_0000_0000_0000_00ff;
      HSIZE_WORD:  full_be = 128'h0000_0000_0000_0000_0000_0000_0000_000f;
      HSIZE_HWORD: full_be = 128'h0000_0000_0000_0000_0000_0000_0000_0003;
      default:     full_be = 128'h0000_0000_0000_0000_0000_0000_0000_0001;
    endcase

    // What are the lesser bits in HADDR?
    case (XLEN)
      1024:    address_offset = 7'b111_1111;
      0512:    address_offset = 7'b011_1111;
      0256:    address_offset = 7'b001_1111;
      0128:    address_offset = 7'b000_1111;
      0064:    address_offset = 7'b000_0111;
      0032:    address_offset = 7'b000_0011;
      0016:    address_offset = 7'b000_0001;
      default: address_offset = 7'b000_0000;
    endcase

    // generate masked address
    haddr_masked = haddr[6:0] & address_offset;

    // create byte-enable
    gen_be = full_be[BE_SIZE-1:0] << haddr_masked;
  endfunction  // gen_be

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    // Replicate the bus decoding and storage for each attached core.
    for (t = 0; t < CORES_PER_TILE; t = t + 1) begin : gen_port
      // generate internal write signal
      // This causes read/write contention[t], which is handled by memory
      // Register the write enable for each accepted AHB address phase.
      always @(posedge hclk) begin : p_write_enable
        if (hready[t]) begin
          we[t] <= hsel[t] & hwrite[t] & (htrans[t] != HTRANS_BUSY) & (htrans[t] != HTRANS_IDLE);
        end else begin
          we[t] <= 1'b0;
        end
      end

      // decode Byte-Enables
      // Decode and register byte strobes from the transfer size and address.
      always @(posedge hclk) begin : p_write_strobes
        if (hready[t]) begin
          be[t] <= gen_be(hsize[t], haddr[t]);
        end
      end

      // store write address
      // Capture the address before the write data phase.
      always @(posedge hclk) begin : p_write_address
        if (hready[t]) begin
          waddr[t] <= haddr[t];
        end
      end

      // Is there read/write contention[t] on the memory?
      assign contention[t] = (waddr[t][MEM_ABITS_LSB+:MEM_ABITS] == haddr[t][MEM_ABITS_LSB+:MEM_ABITS]) & we[t] &
        hsel[t] & hready[t] & ~hwrite[t] & (htrans[t] != HTRANS_BUSY) & (htrans[t] != HTRANS_IDLE);

      // if all bytes were written contention[t] is/can be handled by memory
      // otherwise stall a cycle (forced by N3S)
      // We could do an exception for N3S here, but this file should be technology agnostic
      assign ready[t] = ~(contention[t] & ~&be[t]);

      // Hookup Memory Wrapper
      // Use two-port memory, due to pipelined AHB bus;
      //   the actual write to memory is 1 cycle late, causing read/write overlap
      // This assumes there are input registers on the memory
      peripheral_mpram_generic_ahb4 #(
        .ABITS(MEM_ABITS),
        .DBITS(XLEN)
      ) u_memory (
        .rst_ni(hreset_n),
        .clk_i (hclk),

        .waddr_i(waddr[t][MEM_ABITS_LSB+:MEM_ABITS]),
        .din_i  (hwdata[t]),
        .we_i   (we[t]),
        .be_i   (be[t]),

        .raddr_i(haddr[t][MEM_ABITS_LSB+:MEM_ABITS]),
        .dout_o (mem_dout[t])
      );

      // Write-first bypass logic (integrated from 1r1w wrapper)
      assign mem_contention[t] = we[t] && (haddr[t][MEM_ABITS_LSB+:MEM_ABITS] == waddr[t][MEM_ABITS_LSB+:MEM_ABITS]) &&
        (&be[t]);

      // Delay the data and contention flag for write-forwarding.
      always @(posedge hclk) begin : p_write_bypass
        mem_contention_reg[t] <= mem_contention[t];
        din_dly[t]            <= hwdata[t];
      end

      assign dout[t] = mem_contention_reg[t] ? din_dly[t] : mem_dout[t];

      // AHB bus response
      assign hresp[t] = HRESP_OKAY;  // always OK

      // Select registered output or the direct read-data path.
      if (REGISTERED_OUTPUT == "NO") begin : gen_direct_output
        // Drive ready from the contention check or asynchronously release stalls during reset.
        always @(posedge hclk, negedge hreset_n) begin : p_ready_response
          if (!hreset_n) begin
            hreadyout[t] <= 1'b1;
          end else begin
            hreadyout[t] <= ready[t];
          end
        end
        // Present the selected memory output in the unregistered mode.
        always @* begin : p_read_output
          hrdata[t] = dout[t];
        end
      end else begin : gen_registered_output
        // Insert a cycle for nonsequential reads in the registered output mode.
        always @(posedge hclk, negedge hreset_n) begin : p_read_wait
          if (!hreset_n) begin
            hreadyout[t] <= 1'b1;
          end else if (htrans[t] == HTRANS_NONSEQ && !hwrite[t]) begin
            hreadyout[t] <= 1'b0;
          end else begin
            hreadyout[t] <= 1'b1;
          end
        end
        // Capture read data when the preceding AHB transfer can advance.
        always @(posedge hclk) begin : p_read_output
          if (hready[t]) begin
            hrdata[t] <= dout[t];
          end
        end
      end
    end
  endgenerate
endmodule
