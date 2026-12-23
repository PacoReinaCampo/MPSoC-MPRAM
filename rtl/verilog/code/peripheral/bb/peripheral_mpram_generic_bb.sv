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

// Store one port's data behind the BackBone bus controller.
module peripheral_mpram_generic_bb #(
  parameter AW       = 7,                                 // Word address width ($clog2(MEM_SIZE/2))
  parameter DW       = peripheral_bb_pkg::BB_DATA_WIDTH,  // Data bus width (16-bit)
  parameter MEM_SIZE = 256                                // Memory size in bytes
) (
  // Rising-edge clock.
  input                                       clk,
  // Asynchronously clears storage when high.
  input                                       puc_rst,
  // Enable writes to the low and high halves independently.
  input  [peripheral_bb_pkg::BB_WE_WIDTH-1:0] we,
  // Payload to store on a write.
  input  [                            DW-1:0] din,
  // Word index for the write.
  input  [                            AW-1:0] waddr,
  // Word index for the read.
  input  [                            AW-1:0] raddr,
  // Selected memory word.
  output [                            DW-1:0] dout
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  // Number of addressable sixteen-bit words in the configured byte capacity.
  localparam MEM_WORDS = MEM_SIZE / 2;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  // Word storage indexed by the requested address.
  reg [DW-1:0] mem[0:MEM_WORDS-1];

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Elaboration index for each word.
  genvar word_index;
  generate
    // Give each word independent reset and write logic.
    for (word_index = 0; word_index < MEM_WORDS; word_index = word_index + 1) begin : gen_mem
      // Reset or write this word when its address is selected.
      always @(posedge clk or posedge puc_rst) begin : p_memory_write
        if (puc_rst) begin
          mem[word_index] <= {DW{1'b0}};
        end else if (waddr == word_index[AW-1:0]) begin
          if (we[0]) begin
            mem[word_index][DW/2-1:0] <= din[DW/2-1:0];
          end
          if (we[1]) begin
            mem[word_index][DW-1:DW/2] <= din[DW-1:DW/2];
          end
        end
      end
    end
  endgenerate

  // Read asynchronously and return zero outside the configured memory.
  assign dout = ({1'b0, raddr} < MEM_WORDS[AW:0]) ? mem[raddr] : {DW{1'b0}};

endmodule  // peripheral_mpram_generic_bb
