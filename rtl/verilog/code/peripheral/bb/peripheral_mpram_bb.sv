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
// Copyright (c) 2015-2016 by the author(s)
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

module peripheral_mpram_bb #(
  parameter AW             = 6,    // Address bus
  parameter DW             = 16,   // Data bus
  parameter MEM_SIZE       = 256,  // Memory size in bytes
  parameter CORES_PER_TILE = 8
) (
  input ram_clk,  // RAM clock

  input  [CORES_PER_TILE-1:0][AW-1:0] ram_addr,  // RAM address
  output [CORES_PER_TILE-1:0][DW-1:0] ram_dout,  // RAM data output
  input  [CORES_PER_TILE-1:0][DW-1:0] ram_din,   // RAM data input
  input  [CORES_PER_TILE-1:0]         ram_cen,   // RAM chip enable (low active)
  input  [CORES_PER_TILE-1:0][   1:0] ram_wen    // RAM write enable (low active)
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  genvar t;

  reg  [AW-1:0] ram_addr_reg[CORES_PER_TILE];
  wire          ram_en      [CORES_PER_TILE];
  wire [   1:0] ram_we      [CORES_PER_TILE];

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (t = 0; t < CORES_PER_TILE; t = t + 1) begin : gen_port
      assign ram_en[t] = ~ram_cen[t] & (ram_addr[t] < (MEM_SIZE / 2));
      assign ram_we[t] = {ram_en[t] & ~ram_wen[t][1], ram_en[t] & ~ram_wen[t][0]};

      always @(posedge ram_clk) begin
        if (ram_en[t]) begin
          ram_addr_reg[t] <= ram_addr[t];
        end
      end

      peripheral_mpram_generic_bb #(
        .AW      (AW),
        .DW      (DW),
        .MEM_SIZE(MEM_SIZE)
      ) mpram_generic_bb (
        .clk  (ram_clk),
        .we   (ram_we[t]),
        .din  (ram_din[t]),
        .waddr(ram_addr[t]),
        .raddr(ram_addr_reg[t]),
        .dout (ram_dout[t])
      );
    end
  endgenerate
endmodule  // peripheral_mpram_bb
