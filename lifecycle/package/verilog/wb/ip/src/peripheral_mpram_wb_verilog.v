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
//              Wishbone Bus Interface                                        //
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

module peripheral_mpram_wb_verilog (
  // Common and peripheral signals
  input  wire         wb_clk_i,
  input  wire         wb_rst_i,

  // Wishbone slave interface 0
  input  wire [  7:0] s00_wb_adr,
  input  wire [ 31:0] s00_wb_dat_mosi,
  input  wire [  3:0] s00_wb_sel,
  input  wire         s00_wb_we,
  input  wire [  1:0] s00_wb_bte,
  input  wire [  2:0] s00_wb_cti,
  input  wire         s00_wb_cyc,
  input  wire         s00_wb_stb,
  output wire         s00_wb_ack,
  output wire         s00_wb_err,
  output wire [ 31:0] s00_wb_dat_miso,

  // Wishbone slave interface 1
  input  wire [  7:0] s01_wb_adr,
  input  wire [ 31:0] s01_wb_dat_mosi,
  input  wire [  3:0] s01_wb_sel,
  input  wire         s01_wb_we,
  input  wire [  1:0] s01_wb_bte,
  input  wire [  2:0] s01_wb_cti,
  input  wire         s01_wb_cyc,
  input  wire         s01_wb_stb,
  output wire         s01_wb_ack,
  output wire         s01_wb_err,
  output wire [ 31:0] s01_wb_dat_miso,

  // Wishbone slave interface 2
  input  wire [  7:0] s02_wb_adr,
  input  wire [ 31:0] s02_wb_dat_mosi,
  input  wire [  3:0] s02_wb_sel,
  input  wire         s02_wb_we,
  input  wire [  1:0] s02_wb_bte,
  input  wire [  2:0] s02_wb_cti,
  input  wire         s02_wb_cyc,
  input  wire         s02_wb_stb,
  output wire         s02_wb_ack,
  output wire         s02_wb_err,
  output wire [ 31:0] s02_wb_dat_miso,

  // Wishbone slave interface 3
  input  wire [  7:0] s03_wb_adr,
  input  wire [ 31:0] s03_wb_dat_mosi,
  input  wire [  3:0] s03_wb_sel,
  input  wire         s03_wb_we,
  input  wire [  1:0] s03_wb_bte,
  input  wire [  2:0] s03_wb_cti,
  input  wire         s03_wb_cyc,
  input  wire         s03_wb_stb,
  output wire         s03_wb_ack,
  output wire         s03_wb_err,
  output wire [ 31:0] s03_wb_dat_miso,

  // Wishbone slave interface 4
  input  wire [  7:0] s04_wb_adr,
  input  wire [ 31:0] s04_wb_dat_mosi,
  input  wire [  3:0] s04_wb_sel,
  input  wire         s04_wb_we,
  input  wire [  1:0] s04_wb_bte,
  input  wire [  2:0] s04_wb_cti,
  input  wire         s04_wb_cyc,
  input  wire         s04_wb_stb,
  output wire         s04_wb_ack,
  output wire         s04_wb_err,
  output wire [ 31:0] s04_wb_dat_miso,

  // Wishbone slave interface 5
  input  wire [  7:0] s05_wb_adr,
  input  wire [ 31:0] s05_wb_dat_mosi,
  input  wire [  3:0] s05_wb_sel,
  input  wire         s05_wb_we,
  input  wire [  1:0] s05_wb_bte,
  input  wire [  2:0] s05_wb_cti,
  input  wire         s05_wb_cyc,
  input  wire         s05_wb_stb,
  output wire         s05_wb_ack,
  output wire         s05_wb_err,
  output wire [ 31:0] s05_wb_dat_miso,

  // Wishbone slave interface 6
  input  wire [  7:0] s06_wb_adr,
  input  wire [ 31:0] s06_wb_dat_mosi,
  input  wire [  3:0] s06_wb_sel,
  input  wire         s06_wb_we,
  input  wire [  1:0] s06_wb_bte,
  input  wire [  2:0] s06_wb_cti,
  input  wire         s06_wb_cyc,
  input  wire         s06_wb_stb,
  output wire         s06_wb_ack,
  output wire         s06_wb_err,
  output wire [ 31:0] s06_wb_dat_miso,

  // Wishbone slave interface 7
  input  wire [  7:0] s07_wb_adr,
  input  wire [ 31:0] s07_wb_dat_mosi,
  input  wire [  3:0] s07_wb_sel,
  input  wire         s07_wb_we,
  input  wire [  1:0] s07_wb_bte,
  input  wire [  2:0] s07_wb_cti,
  input  wire         s07_wb_cyc,
  input  wire         s07_wb_stb,
  output wire         s07_wb_ack,
  output wire         s07_wb_err,
  output wire [ 31:0] s07_wb_dat_miso
);

  peripheral_mpram_wb u_peripheral (
    .wb_clk_i               (wb_clk_i),
    .wb_rst_i               (wb_rst_i),
    .wb_adr_i               ({s07_wb_adr, s06_wb_adr, s05_wb_adr, s04_wb_adr, s03_wb_adr, s02_wb_adr, s01_wb_adr, s00_wb_adr}),
    .wb_dat_i               ({s07_wb_dat_mosi, s06_wb_dat_mosi, s05_wb_dat_mosi, s04_wb_dat_mosi, s03_wb_dat_mosi, s02_wb_dat_mosi, s01_wb_dat_mosi, s00_wb_dat_mosi}),
    .wb_sel_i               ({s07_wb_sel, s06_wb_sel, s05_wb_sel, s04_wb_sel, s03_wb_sel, s02_wb_sel, s01_wb_sel, s00_wb_sel}),
    .wb_we_i                ({s07_wb_we, s06_wb_we, s05_wb_we, s04_wb_we, s03_wb_we, s02_wb_we, s01_wb_we, s00_wb_we}),
    .wb_bte_i               ({s07_wb_bte, s06_wb_bte, s05_wb_bte, s04_wb_bte, s03_wb_bte, s02_wb_bte, s01_wb_bte, s00_wb_bte}),
    .wb_cti_i               ({s07_wb_cti, s06_wb_cti, s05_wb_cti, s04_wb_cti, s03_wb_cti, s02_wb_cti, s01_wb_cti, s00_wb_cti}),
    .wb_cyc_i               ({s07_wb_cyc, s06_wb_cyc, s05_wb_cyc, s04_wb_cyc, s03_wb_cyc, s02_wb_cyc, s01_wb_cyc, s00_wb_cyc}),
    .wb_stb_i               ({s07_wb_stb, s06_wb_stb, s05_wb_stb, s04_wb_stb, s03_wb_stb, s02_wb_stb, s01_wb_stb, s00_wb_stb}),
    .wb_ack_o               ({s07_wb_ack, s06_wb_ack, s05_wb_ack, s04_wb_ack, s03_wb_ack, s02_wb_ack, s01_wb_ack, s00_wb_ack}),
    .wb_err_o               ({s07_wb_err, s06_wb_err, s05_wb_err, s04_wb_err, s03_wb_err, s02_wb_err, s01_wb_err, s00_wb_err}),
    .wb_dat_o               ({s07_wb_dat_miso, s06_wb_dat_miso, s05_wb_dat_miso, s04_wb_dat_miso, s03_wb_dat_miso, s02_wb_dat_miso, s01_wb_dat_miso, s00_wb_dat_miso})
  );

endmodule
