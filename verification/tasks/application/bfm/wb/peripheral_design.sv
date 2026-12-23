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
//              MPSoC-MPRAM Verification Template                             //
//              Tasks BFM Design Template                                     //
//              WishBone B4 Bus Interface                                     //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2022-2025 by the author(s)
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

import peripheral_wb_pkg::*;

// Wishbone B4 Slave Template
module peripheral_design #(
  // Number of addressable data words.
  parameter MEM_DEPTH = 64
) (
  // Wishbone clock and active-high synchronous reset.
  input logic wb_clk_i,
  input logic wb_rst_i,

  // Wishbone request address, payload and write lane selection.
  input logic [WB_ADDR_WIDTH-1:0] wb_adr_i,
  input logic [WB_DATA_WIDTH-1:0] wb_dat_i,
  input logic [ WB_SEL_WIDTH-1:0] wb_sel_i,
  input logic                     wb_we_i,
  // Cycle and strobe qualify the request alongside the burst attributes.
  input logic                     wb_cyc_i,
  input logic                     wb_stb_i,
  input logic [              2:0] wb_cti_i,
  input logic [              1:0] wb_bte_i,

  // Read payload and cycle termination outputs.
  output logic [WB_DATA_WIDTH-1:0] wb_dat_o,
  output logic                     wb_ack_o,
  output logic                     wb_err_o,
  output logic                     wb_rty_o
);

  // Word storage for transactions accepted by the bus interface.
  logic [WB_DATA_WIDTH-1:0] memory[0:MEM_DEPTH-1];

  // Decode a word index from bits 7 through 2 and reject addresses above the 256-byte window.
  wire [5:0] word_idx = wb_adr_i[7:2];
  wire       addr_oob = (wb_adr_i[WB_ADDR_WIDTH-1:8] != '0);
  // Accept a request only while neither acknowledgement nor error is asserted.
  wire       req_fire = wb_cyc_i && wb_stb_i && !wb_ack_o && !wb_err_o;

  // Index the complete array when clearing memory during reset.
  integer reset_word_index;
  // Select a byte lane during a strobed write.
  integer write_byte_index;

  assign wb_rty_o = 1'b0;

  // Acknowledge selected cycles and apply byte writes on the bus clock.
  always @(posedge wb_clk_i) begin : p_bus_transfer
    if (wb_rst_i) begin
      for (reset_word_index = 0; reset_word_index < MEM_DEPTH; reset_word_index = reset_word_index + 1) begin
        memory[reset_word_index] <= '0;
      end
      wb_dat_o <= '0;
      wb_ack_o <= 1'b0;
      wb_err_o <= 1'b0;
    end else begin
      wb_ack_o <= 1'b0;
      wb_err_o <= 1'b0;

      if (req_fire) begin
        if (addr_oob) begin
          wb_err_o <= 1'b1;
          wb_dat_o <= '0;
        end else begin
          wb_ack_o <= 1'b1;
          if (wb_we_i) begin
            for (write_byte_index = 0; write_byte_index < WB_SEL_WIDTH; write_byte_index = write_byte_index + 1) begin
              if (wb_sel_i[write_byte_index]) begin
                memory[word_idx][8*write_byte_index+:8] <= wb_dat_i[8*write_byte_index+:8];
              end
            end
          end else begin
            wb_dat_o <= memory[word_idx];
          end
        end
      end
    end
  end

endmodule
