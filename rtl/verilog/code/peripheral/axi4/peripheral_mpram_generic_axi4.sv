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

// Store one port's data behind the AXI4 bus controller.
module peripheral_mpram_generic_axi4 #(
  // Number of bits in a word address.
  parameter AXI_ADDR_WIDTH = 10,
  // Number of bits in a data word.
  parameter AXI_DATA_WIDTH = 32
) (
  // Active-low asynchronous reset for the read register.
  input rst_ni,
  // Rising-edge clock.
  input clk_i,

  // Qualifies requested memory transfers.
  input req_i,
  // Selects writes when high.
  input we_i,

  // One write enable per byte lane, ordered from least significant to most significant.
  input [AXI_DATA_WIDTH/8-1:0] be_i,

  // Word index for the addressed memory transfer.
  input [AXI_ADDR_WIDTH-1:0] addr_i,
  // Payload to store on a write.
  input [AXI_DATA_WIDTH-1:0] data_i,

  // Registered output word.
  output reg [AXI_DATA_WIDTH-1:0] data_o
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  // Elaboration index for each byte.
  genvar byte_index;

  // Word storage indexed by the requested address.
  logic [AXI_DATA_WIDTH-1:0] mem_array[2**AXI_ADDR_WIDTH-1:0];  // memory array

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Use one writer per byte lane, with a shorter slice for a partial lane.
  generate
    // Elaborate one write process for each enabled byte lane.
    for (byte_index = 0; byte_index < AXI_DATA_WIDTH / 8; byte_index = byte_index + 1) begin : gen_write_lanes
      // Clip the last write slice to the word boundary.
      if (byte_index * 8 + 8 > AXI_DATA_WIDTH) begin : gen_partial_lane
        // Write the remaining high bits of the word.
        always @(posedge clk_i) begin : p_write_partial
          if (req_i && we_i && be_i[byte_index]) begin
            mem_array[addr_i][AXI_DATA_WIDTH-1:byte_index*8] <= data_i[AXI_DATA_WIDTH-1:byte_index*8];
          end
        end
      end else begin : gen_complete_lane  // Select a full eight-bit slice for this lane.
        // Write a complete byte on an enabled rising edge.
        always @(posedge clk_i) begin : p_write_byte
          if (req_i && we_i && be_i[byte_index]) begin
            mem_array[addr_i][byte_index*8+:8] <= data_i[byte_index*8+:8];
          end
        end
      end
    end
  endgenerate

  // read side

  // per Altera's recommendations. Prevents bypass logic
  // Clear the read register on reset and sample the addressed word on each rising edge outside reset.
  always @(posedge clk_i or negedge rst_ni) begin : p_memory_read
    if (~rst_ni) begin
      data_o <= '0;
    end else begin
      data_o <= mem_array[addr_i];
    end
  end
endmodule
