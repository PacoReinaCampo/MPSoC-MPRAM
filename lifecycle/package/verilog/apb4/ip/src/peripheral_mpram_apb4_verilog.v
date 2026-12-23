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
//              APB4 Bus Interface                                            //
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

module peripheral_mpram_apb4_verilog (  // Adapt the scalar packaged APB4 ports to the core's indexed bus ports.
  // Common and peripheral signals
  input wire PRESETn,
  input wire PCLK,

  // APB4 slave interface 0
  input  wire [31:0] s00_apb4_paddr,
  input  wire        s00_apb4_psel,
  input  wire        s00_apb4_penable,
  input  wire        s00_apb4_pwrite,
  input  wire [31:0] s00_apb4_pwdata,
  input  wire [ 3:0] s00_apb4_pstrb,
  output wire [31:0] s00_apb4_prdata,
  output wire        s00_apb4_pready,
  output wire        s00_apb4_pslverr,

  // APB4 slave interface 1
  input  wire [31:0] s01_apb4_paddr,
  input  wire        s01_apb4_psel,
  input  wire        s01_apb4_penable,
  input  wire        s01_apb4_pwrite,
  input  wire [31:0] s01_apb4_pwdata,
  input  wire [ 3:0] s01_apb4_pstrb,
  output wire [31:0] s01_apb4_prdata,
  output wire        s01_apb4_pready,
  output wire        s01_apb4_pslverr,

  // APB4 slave interface 2
  input  wire [31:0] s02_apb4_paddr,
  input  wire        s02_apb4_psel,
  input  wire        s02_apb4_penable,
  input  wire        s02_apb4_pwrite,
  input  wire [31:0] s02_apb4_pwdata,
  input  wire [ 3:0] s02_apb4_pstrb,
  output wire [31:0] s02_apb4_prdata,
  output wire        s02_apb4_pready,
  output wire        s02_apb4_pslverr,

  // APB4 slave interface 3
  input  wire [31:0] s03_apb4_paddr,
  input  wire        s03_apb4_psel,
  input  wire        s03_apb4_penable,
  input  wire        s03_apb4_pwrite,
  input  wire [31:0] s03_apb4_pwdata,
  input  wire [ 3:0] s03_apb4_pstrb,
  output wire [31:0] s03_apb4_prdata,
  output wire        s03_apb4_pready,
  output wire        s03_apb4_pslverr,

  // APB4 slave interface 4
  input  wire [31:0] s04_apb4_paddr,
  input  wire        s04_apb4_psel,
  input  wire        s04_apb4_penable,
  input  wire        s04_apb4_pwrite,
  input  wire [31:0] s04_apb4_pwdata,
  input  wire [ 3:0] s04_apb4_pstrb,
  output wire [31:0] s04_apb4_prdata,
  output wire        s04_apb4_pready,
  output wire        s04_apb4_pslverr,

  // APB4 slave interface 5
  input  wire [31:0] s05_apb4_paddr,
  input  wire        s05_apb4_psel,
  input  wire        s05_apb4_penable,
  input  wire        s05_apb4_pwrite,
  input  wire [31:0] s05_apb4_pwdata,
  input  wire [ 3:0] s05_apb4_pstrb,
  output wire [31:0] s05_apb4_prdata,
  output wire        s05_apb4_pready,
  output wire        s05_apb4_pslverr,

  // APB4 slave interface 6
  input  wire [31:0] s06_apb4_paddr,
  input  wire        s06_apb4_psel,
  input  wire        s06_apb4_penable,
  input  wire        s06_apb4_pwrite,
  input  wire [31:0] s06_apb4_pwdata,
  input  wire [ 3:0] s06_apb4_pstrb,
  output wire [31:0] s06_apb4_prdata,
  output wire        s06_apb4_pready,
  output wire        s06_apb4_pslverr,

  // APB4 slave interface 7
  input  wire [31:0] s07_apb4_paddr,
  input  wire        s07_apb4_psel,
  input  wire        s07_apb4_penable,
  input  wire        s07_apb4_pwrite,
  input  wire [31:0] s07_apb4_pwdata,
  input  wire [ 3:0] s07_apb4_pstrb,
  output wire [31:0] s07_apb4_prdata,
  output wire        s07_apb4_pready,
  output wire        s07_apb4_pslverr
);

  peripheral_mpram_apb4 u_peripheral (  // Gather the eight packaged interface instances into indexed bus connections.
    .paddr({
      s07_apb4_paddr,
      s06_apb4_paddr,
      s05_apb4_paddr,
      s04_apb4_paddr,
      s03_apb4_paddr,
      s02_apb4_paddr,
      s01_apb4_paddr,
      s00_apb4_paddr
    }),
    .preset_n(PRESETn),
    .pclk(PCLK),
    .psel({
      s07_apb4_psel,
      s06_apb4_psel,
      s05_apb4_psel,
      s04_apb4_psel,
      s03_apb4_psel,
      s02_apb4_psel,
      s01_apb4_psel,
      s00_apb4_psel
    }),
    .penable({
      s07_apb4_penable,
      s06_apb4_penable,
      s05_apb4_penable,
      s04_apb4_penable,
      s03_apb4_penable,
      s02_apb4_penable,
      s01_apb4_penable,
      s00_apb4_penable
    }),
    .pwrite({
      s07_apb4_pwrite,
      s06_apb4_pwrite,
      s05_apb4_pwrite,
      s04_apb4_pwrite,
      s03_apb4_pwrite,
      s02_apb4_pwrite,
      s01_apb4_pwrite,
      s00_apb4_pwrite
    }),
    .pwdata({
      s07_apb4_pwdata,
      s06_apb4_pwdata,
      s05_apb4_pwdata,
      s04_apb4_pwdata,
      s03_apb4_pwdata,
      s02_apb4_pwdata,
      s01_apb4_pwdata,
      s00_apb4_pwdata
    }),
    .pstrb({
      s07_apb4_pstrb,
      s06_apb4_pstrb,
      s05_apb4_pstrb,
      s04_apb4_pstrb,
      s03_apb4_pstrb,
      s02_apb4_pstrb,
      s01_apb4_pstrb,
      s00_apb4_pstrb
    }),
    .prdata({
      s07_apb4_prdata,
      s06_apb4_prdata,
      s05_apb4_prdata,
      s04_apb4_prdata,
      s03_apb4_prdata,
      s02_apb4_prdata,
      s01_apb4_prdata,
      s00_apb4_prdata
    }),
    .pready({
      s07_apb4_pready,
      s06_apb4_pready,
      s05_apb4_pready,
      s04_apb4_pready,
      s03_apb4_pready,
      s02_apb4_pready,
      s01_apb4_pready,
      s00_apb4_pready
    }),
    .pslverr({
      s07_apb4_pslverr,
      s06_apb4_pslverr,
      s05_apb4_pslverr,
      s04_apb4_pslverr,
      s03_apb4_pslverr,
      s02_apb4_pslverr,
      s01_apb4_pslverr,
      s00_apb4_pslverr
    })
  );

endmodule
