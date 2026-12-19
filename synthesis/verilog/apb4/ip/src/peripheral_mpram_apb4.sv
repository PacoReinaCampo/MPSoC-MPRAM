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
//              AMBA4 APB Bus Interface                                       //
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

import peripheral_apb4_pkg::*;

module peripheral_mpram_apb4 #(
  parameter MEM_SIZE       = 256,         // Memory in Bytes
  parameter MEM_DEPTH      = 256,         // Memory depth
  parameter PLEN           = PADDR_SIZE,
  parameter XLEN           = PDATA_SIZE,
  parameter CORES_PER_TILE = 8
) (
  input PRESETn,
  input PCLK,

  // APB4 Slave Interfaces
  input  [CORES_PER_TILE-1:0]                  PSEL,
  input  [CORES_PER_TILE-1:0]                  PENABLE,
  input  [CORES_PER_TILE-1:0][PLEN       -1:0] PADDR,
  input  [CORES_PER_TILE-1:0]                  PWRITE,
  input  [CORES_PER_TILE-1:0][XLEN       -1:0] PWDATA,
  input  [CORES_PER_TILE-1:0][(XLEN+7)/8 -1:0] PSTRB,
  output [CORES_PER_TILE-1:0][XLEN       -1:0] PRDATA,
  output [CORES_PER_TILE-1:0]                  PREADY,
  output [CORES_PER_TILE-1:0]                  PSLVERR
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  localparam BE_SIZE = (XLEN + 7) / 8;

  localparam MEM_SIZE_DEPTH = 8 * MEM_SIZE / XLEN;
  localparam REAL_MEM_DEPTH = MEM_DEPTH > MEM_SIZE_DEPTH ? MEM_DEPTH : MEM_SIZE_DEPTH;
  localparam MEM_ABITS = $clog2(REAL_MEM_DEPTH);
  localparam MEM_ABITS_LSB = $clog2(BE_SIZE);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  genvar t;

  logic               req_int[CORES_PER_TILE];
  logic               we_int [CORES_PER_TILE];
  logic [BE_SIZE-1:0] be_int [CORES_PER_TILE];
  logic [XLEN   -1:0] dout   [CORES_PER_TILE];

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (t = 0; t < CORES_PER_TILE; t = t + 1) begin : gen_port
      // Read on SETUP phase so data is ready on ACCESS phase (0 wait states);
      // Write commits at the end of ACCESS phase.
      assign req_int[t] = PSEL[t] & ((PWRITE[t] & PENABLE[t]) | (~PWRITE[t] & ~PENABLE[t]));
      assign we_int[t]  = PSEL[t] & PENABLE[t] & PWRITE[t];
      assign be_int[t]  = PSTRB[t];

      peripheral_mpram_generic_apb4 #(
        .ABITS(MEM_ABITS),
        .DBITS(XLEN)
      ) mpram_generic_apb4 (
        .rst_ni(PRESETn),
        .clk_i (PCLK),

        .req_i (req_int[t]),
        .we_i  (we_int[t]),
        .be_i  (be_int[t]),
        .addr_i(PADDR[t][MEM_ABITS_LSB+:MEM_ABITS]),
        .din_i (PWDATA[t]),
        .dout_o(dout[t])
      );

      // APB4 bus response
      assign PRDATA[t]  = dout[t];
      assign PREADY[t]  = 1'b1;
      assign PSLVERR[t] = 1'b0;
    end
  endgenerate
endmodule
