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
//              TileLink Bus Interface                                        //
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

module peripheral_mpram_tl_verilog (  // Adapt the scalar packaged TileLink ports to the core's indexed bus ports.
  // Common and peripheral signals
  input wire rst,
  input wire clk,

  // BIU slave interface 0
  input  wire        s00_biu_stb,
  output wire        s00_biu_stb_ack,
  output wire        s00_biu_d_ack,
  input  wire [63:0] s00_biu_d,
  input  wire [63:0] s00_biu_adri,
  output wire [63:0] s00_biu_adro,
  input  wire [ 2:0] s00_biu_size,
  input  wire [ 2:0] s00_biu_type,
  input  wire [ 2:0] s00_biu_prot,
  input  wire        s00_biu_lock,
  input  wire        s00_biu_we,
  output wire [63:0] s00_biu_q,
  output wire        s00_biu_ack,
  output wire        s00_biu_err,

  // BIU slave interface 1
  input  wire        s01_biu_stb,
  output wire        s01_biu_stb_ack,
  output wire        s01_biu_d_ack,
  input  wire [63:0] s01_biu_d,
  input  wire [63:0] s01_biu_adri,
  output wire [63:0] s01_biu_adro,
  input  wire [ 2:0] s01_biu_size,
  input  wire [ 2:0] s01_biu_type,
  input  wire [ 2:0] s01_biu_prot,
  input  wire        s01_biu_lock,
  input  wire        s01_biu_we,
  output wire [63:0] s01_biu_q,
  output wire        s01_biu_ack,
  output wire        s01_biu_err,

  // BIU slave interface 2
  input  wire        s02_biu_stb,
  output wire        s02_biu_stb_ack,
  output wire        s02_biu_d_ack,
  input  wire [63:0] s02_biu_d,
  input  wire [63:0] s02_biu_adri,
  output wire [63:0] s02_biu_adro,
  input  wire [ 2:0] s02_biu_size,
  input  wire [ 2:0] s02_biu_type,
  input  wire [ 2:0] s02_biu_prot,
  input  wire        s02_biu_lock,
  input  wire        s02_biu_we,
  output wire [63:0] s02_biu_q,
  output wire        s02_biu_ack,
  output wire        s02_biu_err,

  // BIU slave interface 3
  input  wire        s03_biu_stb,
  output wire        s03_biu_stb_ack,
  output wire        s03_biu_d_ack,
  input  wire [63:0] s03_biu_d,
  input  wire [63:0] s03_biu_adri,
  output wire [63:0] s03_biu_adro,
  input  wire [ 2:0] s03_biu_size,
  input  wire [ 2:0] s03_biu_type,
  input  wire [ 2:0] s03_biu_prot,
  input  wire        s03_biu_lock,
  input  wire        s03_biu_we,
  output wire [63:0] s03_biu_q,
  output wire        s03_biu_ack,
  output wire        s03_biu_err,

  // BIU slave interface 4
  input  wire        s04_biu_stb,
  output wire        s04_biu_stb_ack,
  output wire        s04_biu_d_ack,
  input  wire [63:0] s04_biu_d,
  input  wire [63:0] s04_biu_adri,
  output wire [63:0] s04_biu_adro,
  input  wire [ 2:0] s04_biu_size,
  input  wire [ 2:0] s04_biu_type,
  input  wire [ 2:0] s04_biu_prot,
  input  wire        s04_biu_lock,
  input  wire        s04_biu_we,
  output wire [63:0] s04_biu_q,
  output wire        s04_biu_ack,
  output wire        s04_biu_err,

  // BIU slave interface 5
  input  wire        s05_biu_stb,
  output wire        s05_biu_stb_ack,
  output wire        s05_biu_d_ack,
  input  wire [63:0] s05_biu_d,
  input  wire [63:0] s05_biu_adri,
  output wire [63:0] s05_biu_adro,
  input  wire [ 2:0] s05_biu_size,
  input  wire [ 2:0] s05_biu_type,
  input  wire [ 2:0] s05_biu_prot,
  input  wire        s05_biu_lock,
  input  wire        s05_biu_we,
  output wire [63:0] s05_biu_q,
  output wire        s05_biu_ack,
  output wire        s05_biu_err,

  // BIU slave interface 6
  input  wire        s06_biu_stb,
  output wire        s06_biu_stb_ack,
  output wire        s06_biu_d_ack,
  input  wire [63:0] s06_biu_d,
  input  wire [63:0] s06_biu_adri,
  output wire [63:0] s06_biu_adro,
  input  wire [ 2:0] s06_biu_size,
  input  wire [ 2:0] s06_biu_type,
  input  wire [ 2:0] s06_biu_prot,
  input  wire        s06_biu_lock,
  input  wire        s06_biu_we,
  output wire [63:0] s06_biu_q,
  output wire        s06_biu_ack,
  output wire        s06_biu_err,

  // BIU slave interface 7
  input  wire        s07_biu_stb,
  output wire        s07_biu_stb_ack,
  output wire        s07_biu_d_ack,
  input  wire [63:0] s07_biu_d,
  input  wire [63:0] s07_biu_adri,
  output wire [63:0] s07_biu_adro,
  input  wire [ 2:0] s07_biu_size,
  input  wire [ 2:0] s07_biu_type,
  input  wire [ 2:0] s07_biu_prot,
  input  wire        s07_biu_lock,
  input  wire        s07_biu_we,
  output wire [63:0] s07_biu_q,
  output wire        s07_biu_ack,
  output wire        s07_biu_err
);

  peripheral_mpram_tl u_peripheral (  // Gather the eight packaged interface instances into indexed bus connections.
    .rst(rst),
    .clk(clk),
    .biu_stb_i({
      s07_biu_stb, s06_biu_stb, s05_biu_stb, s04_biu_stb, s03_biu_stb, s02_biu_stb, s01_biu_stb, s00_biu_stb
    }),
    .biu_stb_ack_o({
      s07_biu_stb_ack,
      s06_biu_stb_ack,
      s05_biu_stb_ack,
      s04_biu_stb_ack,
      s03_biu_stb_ack,
      s02_biu_stb_ack,
      s01_biu_stb_ack,
      s00_biu_stb_ack
    }),
    .biu_d_ack_o({
      s07_biu_d_ack,
      s06_biu_d_ack,
      s05_biu_d_ack,
      s04_biu_d_ack,
      s03_biu_d_ack,
      s02_biu_d_ack,
      s01_biu_d_ack,
      s00_biu_d_ack
    }),
    .biu_d_i({s07_biu_d, s06_biu_d, s05_biu_d, s04_biu_d, s03_biu_d, s02_biu_d, s01_biu_d, s00_biu_d}),
    .biu_adri_i({
      s07_biu_adri, s06_biu_adri, s05_biu_adri, s04_biu_adri, s03_biu_adri, s02_biu_adri, s01_biu_adri, s00_biu_adri
    }),
    .biu_adro_o({
      s07_biu_adro, s06_biu_adro, s05_biu_adro, s04_biu_adro, s03_biu_adro, s02_biu_adro, s01_biu_adro, s00_biu_adro
    }),
    .biu_size_i({
      s07_biu_size, s06_biu_size, s05_biu_size, s04_biu_size, s03_biu_size, s02_biu_size, s01_biu_size, s00_biu_size
    }),
    .biu_type_i({
      s07_biu_type, s06_biu_type, s05_biu_type, s04_biu_type, s03_biu_type, s02_biu_type, s01_biu_type, s00_biu_type
    }),
    .biu_prot_i({
      s07_biu_prot, s06_biu_prot, s05_biu_prot, s04_biu_prot, s03_biu_prot, s02_biu_prot, s01_biu_prot, s00_biu_prot
    }),
    .biu_lock_i({
      s07_biu_lock, s06_biu_lock, s05_biu_lock, s04_biu_lock, s03_biu_lock, s02_biu_lock, s01_biu_lock, s00_biu_lock
    }),
    .biu_we_i({s07_biu_we, s06_biu_we, s05_biu_we, s04_biu_we, s03_biu_we, s02_biu_we, s01_biu_we, s00_biu_we}),
    .biu_q_o({s07_biu_q, s06_biu_q, s05_biu_q, s04_biu_q, s03_biu_q, s02_biu_q, s01_biu_q, s00_biu_q}),
    .biu_ack_o({
      s07_biu_ack, s06_biu_ack, s05_biu_ack, s04_biu_ack, s03_biu_ack, s02_biu_ack, s01_biu_ack, s00_biu_ack
    }),
    .biu_err_o({s07_biu_err, s06_biu_err, s05_biu_err, s04_biu_err, s03_biu_err, s02_biu_err, s01_biu_err, s00_biu_err})
  );

endmodule
