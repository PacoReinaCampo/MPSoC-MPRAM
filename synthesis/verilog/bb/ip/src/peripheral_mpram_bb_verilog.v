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
//              MPSoC-MPRAM CPU                                               //
//              Multi Port SRAM                                               //
//              BB Bus Interface                                              //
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

module peripheral_mpram_bb_verilog (
  // Common and peripheral signals
  input  wire         mclk,
  input  wire         puc_rst,

  // BB slave interface 0
  output wire [ 15:0] s00_bb_dout,
  input  wire [ 13:0] s00_bb_addr,
  input  wire [ 15:0] s00_bb_din,
  input  wire         s00_bb_en,
  input  wire [  1:0] s00_bb_we,

  // BB slave interface 1
  output wire [ 15:0] s01_bb_dout,
  input  wire [ 13:0] s01_bb_addr,
  input  wire [ 15:0] s01_bb_din,
  input  wire         s01_bb_en,
  input  wire [  1:0] s01_bb_we,

  // BB slave interface 2
  output wire [ 15:0] s02_bb_dout,
  input  wire [ 13:0] s02_bb_addr,
  input  wire [ 15:0] s02_bb_din,
  input  wire         s02_bb_en,
  input  wire [  1:0] s02_bb_we,

  // BB slave interface 3
  output wire [ 15:0] s03_bb_dout,
  input  wire [ 13:0] s03_bb_addr,
  input  wire [ 15:0] s03_bb_din,
  input  wire         s03_bb_en,
  input  wire [  1:0] s03_bb_we,

  // BB slave interface 4
  output wire [ 15:0] s04_bb_dout,
  input  wire [ 13:0] s04_bb_addr,
  input  wire [ 15:0] s04_bb_din,
  input  wire         s04_bb_en,
  input  wire [  1:0] s04_bb_we,

  // BB slave interface 5
  output wire [ 15:0] s05_bb_dout,
  input  wire [ 13:0] s05_bb_addr,
  input  wire [ 15:0] s05_bb_din,
  input  wire         s05_bb_en,
  input  wire [  1:0] s05_bb_we,

  // BB slave interface 6
  output wire [ 15:0] s06_bb_dout,
  input  wire [ 13:0] s06_bb_addr,
  input  wire [ 15:0] s06_bb_din,
  input  wire         s06_bb_en,
  input  wire [  1:0] s06_bb_we,

  // BB slave interface 7
  output wire [ 15:0] s07_bb_dout,
  input  wire [ 13:0] s07_bb_addr,
  input  wire [ 15:0] s07_bb_din,
  input  wire         s07_bb_en,
  input  wire [  1:0] s07_bb_we
);

  peripheral_mpram_bb u_peripheral (
    .per_dout               ({s07_bb_dout, s06_bb_dout, s05_bb_dout, s04_bb_dout, s03_bb_dout, s02_bb_dout, s01_bb_dout, s00_bb_dout}),
    .mclk                   (mclk),
    .per_addr               ({s07_bb_addr, s06_bb_addr, s05_bb_addr, s04_bb_addr, s03_bb_addr, s02_bb_addr, s01_bb_addr, s00_bb_addr}),
    .per_din                ({s07_bb_din, s06_bb_din, s05_bb_din, s04_bb_din, s03_bb_din, s02_bb_din, s01_bb_din, s00_bb_din}),
    .per_en                 ({s07_bb_en, s06_bb_en, s05_bb_en, s04_bb_en, s03_bb_en, s02_bb_en, s01_bb_en, s00_bb_en}),
    .per_we                 ({s07_bb_we, s06_bb_we, s05_bb_we, s04_bb_we, s03_bb_we, s02_bb_we, s01_bb_we, s00_bb_we}),
    .puc_rst                (puc_rst)
  );

endmodule
