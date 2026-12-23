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
//              MSP430 CPU                                                    //
//              Multi Port RAM                                                //
//              BackBone Bus Interface                                        //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2015-2025 by the author(s)
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions
// are met:
//     * Redistributions of source code must retain the above copyright
//       notice, this list of conditions and the following disclaimer.
//     * Redistributions in binary form must reproduce the above copyright
//       notice, this list of conditions and the following disclaimer in the
//       documentation and/or other materials provided with the distribution.
//     * Neither the name of the authors nor the names of its contributors
//       may be used to endorse or promote products derived from this software
//       without specific prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO THE
// IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE
// ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
// LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY,
// OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
// SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
// INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
// CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
// ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF
// THE POSSIBILITY OF SUCH DAMAGE
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Olivier Girard <olgirard@gmail.com>
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

// 16-bit BackBone Bus Multi-Port RAM
module peripheral_mpram_bb #(  // Map BackBone transactions onto a separate memory port for each core.
  parameter [14:0] BASE_ADDR      = peripheral_bb_pkg::BB_BASE_ADDR,   // Peripheral base byte address
  parameter        MEM_SIZE       = 256,                               // Memory size in bytes
  parameter        AW             = $clog2(MEM_SIZE / 2),              // Word address width
  parameter        DW             = peripheral_bb_pkg::BB_DATA_WIDTH,  // Data bus width (16-bit)
  // Number of independent memory ports.
  parameter        CORES_PER_TILE = 8
) (
  output [CORES_PER_TILE-1:0][peripheral_bb_pkg::BB_DATA_WIDTH-1:0] per_dout,  // Peripheral data output
  input                                                             mclk,      // Main system clock
  // Peripheral address (14-bit word address)
  input  [CORES_PER_TILE-1:0][peripheral_bb_pkg::BB_ADDR_WIDTH-1:0] per_addr,
  input  [CORES_PER_TILE-1:0][peripheral_bb_pkg::BB_DATA_WIDTH-1:0] per_din,   // Peripheral data input
  input  [CORES_PER_TILE-1:0]                                       per_en,    // Peripheral enable (high active)
  // Peripheral write enable (high active, byte strobes)
  input  [CORES_PER_TILE-1:0][  peripheral_bb_pkg::BB_WE_WIDTH-1:0] per_we,
  input                                                             puc_rst    // Main system reset (high active)
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  localparam BB_ADDR_WIDTH = peripheral_bb_pkg::BB_ADDR_WIDTH;
  localparam BB_DATA_WIDTH = peripheral_bb_pkg::BB_DATA_WIDTH;
  localparam BB_WE_WIDTH = peripheral_bb_pkg::BB_WE_WIDTH;

  localparam [BB_ADDR_WIDTH-1:0] BASE_WORD = BASE_ADDR[14:1];
  localparam MEM_WORDS = MEM_SIZE / 2;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  genvar t;

  // Select the per-core memory window before decoding access strobes.
  wire                     reg_sel    [CORES_PER_TILE];
  wire [BB_ADDR_WIDTH-1:0] word_offset[CORES_PER_TILE];
  wire [           AW-1:0] mem_addr   [CORES_PER_TILE];
  wire                     reg_read   [CORES_PER_TILE];
  wire [  BB_WE_WIDTH-1:0] reg_we     [CORES_PER_TILE];
  wire                     reg_rd     [CORES_PER_TILE];
  wire [           DW-1:0] mem_dout   [CORES_PER_TILE];

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    // Replicate the bus decoding and storage for each attached core.
    for (t = 0; t < CORES_PER_TILE; t = t + 1) begin : gen_port
      // 1) Address decoder
      assign reg_sel[t] = per_en[t] & (per_addr[t] >= BASE_WORD) &
        (per_addr[t] < (BASE_WORD + MEM_WORDS[BB_ADDR_WIDTH-1:0]));
      assign word_offset[t] = per_addr[t] - BASE_WORD;
      assign mem_addr[t] = word_offset[t][AW-1:0];

      // 2) Read / byte-lane write enables
      assign reg_read[t] = ~(|per_we[t]);
      assign reg_we[t]   = {reg_sel[t] & per_we[t][1], reg_sel[t] & per_we[t][0]};
      assign reg_rd[t]   = reg_sel[t] & reg_read[t];

      // 3) Generic 16-bit MPRAM storage
      peripheral_mpram_generic_bb #(
        .AW      (AW),
        .DW      (DW),
        .MEM_SIZE(MEM_SIZE)
      ) u_memory (
        .clk    (mclk),
        .puc_rst(puc_rst),
        .we     (reg_we[t]),
        .din    (per_din[t]),
        .waddr  (mem_addr[t]),
        .raddr  (mem_addr[t]),
        .dout   (mem_dout[t])
      );

      // 4) Data output generation (OR-bus compatible: 16'h0000 when unselected or during write)
      assign per_dout[t] = reg_rd[t] ? mem_dout[t] : {BB_DATA_WIDTH{1'b0}};
    end
  endgenerate

endmodule  // peripheral_mpram_bb
