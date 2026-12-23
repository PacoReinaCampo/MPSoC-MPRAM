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
//              Memory - Technology Independent (Inferrable) Memory Wrapper   //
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

// Store one port's data behind the AHB4 bus controller.
module peripheral_mpram_generic_ahb4 #(
  // Number of bits in a word address.
  parameter ABITS = 10,
  // Number of bits in a data word.
  parameter DBITS = 32
) (
  // Reset port reserved by the instantiating interface.
  input rst_ni,
  // Rising-edge clock.
  input clk_i,

  // Write side
  // Word index for the write.
  input [ ABITS     -1:0] waddr_i,
  // Payload to store on a write.
  input [ DBITS     -1:0] din_i,
  // Selects writes when high.
  input                   we_i,
  // One write enable per byte lane, ordered from least significant to most significant.
  input [(DBITS+7)/8-1:0] be_i,

  // Read side
  // Word index for the read.
  input      [ABITS     -1:0] raddr_i,
  // Registered output word.
  output reg [DBITS     -1:0] dout_o
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  // Elaboration index for each byte.
  genvar byte_index;

  // Word storage indexed by the requested address.
  logic [DBITS-1:0] mem_array[2**ABITS -1:0];  // memory array

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Use one writer per byte lane, with a shorter slice for a partial lane.
  generate
    // Elaborate one write process for each enabled byte lane.
    for (byte_index = 0; byte_index < (DBITS + 7) / 8; byte_index = byte_index + 1) begin : gen_write_lanes
      // Clip the last write slice to the word boundary.
      if (byte_index * 8 + 8 > DBITS) begin : gen_partial_lane
        // Write the remaining high bits of the word.
        always @(posedge clk_i) begin : p_write_partial
          if (we_i && be_i[byte_index]) begin
            mem_array[waddr_i][DBITS-1:byte_index*8] <= din_i[DBITS-1:byte_index*8];
          end
        end
      end else begin : gen_complete_lane  // Select a full eight-bit slice for this lane.
        // Write a complete byte on an enabled rising edge.
        always @(posedge clk_i) begin : p_write_byte
          if (we_i && be_i[byte_index]) begin
            mem_array[waddr_i][byte_index*8+:8] <= din_i[byte_index*8+:8];
          end
        end
      end
    end
  endgenerate

  // read side

  // per Altera's recommendations. Prevents bypass logic
  // Register the addressed word every cycle without a write bypass.
  always @(posedge clk_i) begin : p_memory_read
    dout_o <= mem_array[raddr_i];
  end
endmodule
