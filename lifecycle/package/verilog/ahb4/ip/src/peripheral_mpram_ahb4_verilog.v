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
//              AHB4 Bus Interface                                            //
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

module peripheral_mpram_ahb4_verilog (  // Adapt the scalar packaged AHB4 ports to the core's indexed bus ports.
  // Common and peripheral signals
  input wire HRESETn,
  input wire HCLK,

  // AHB4 slave interface 0
  input  wire        s00_ahb4_hsel,
  input  wire [63:0] s00_ahb4_haddr,
  input  wire [63:0] s00_ahb4_hwdata,
  output wire [63:0] s00_ahb4_hrdata,
  input  wire        s00_ahb4_hwrite,
  input  wire [ 2:0] s00_ahb4_hsize,
  input  wire [ 2:0] s00_ahb4_hburst,
  input  wire [ 3:0] s00_ahb4_hprot,
  input  wire [ 1:0] s00_ahb4_htrans,
  input  wire        s00_ahb4_hmastlock,
  input  wire        s00_ahb4_hready,
  output wire        s00_ahb4_hreadyout,
  output wire        s00_ahb4_hresp,

  // AHB4 slave interface 1
  input  wire        s01_ahb4_hsel,
  input  wire [63:0] s01_ahb4_haddr,
  input  wire [63:0] s01_ahb4_hwdata,
  output wire [63:0] s01_ahb4_hrdata,
  input  wire        s01_ahb4_hwrite,
  input  wire [ 2:0] s01_ahb4_hsize,
  input  wire [ 2:0] s01_ahb4_hburst,
  input  wire [ 3:0] s01_ahb4_hprot,
  input  wire [ 1:0] s01_ahb4_htrans,
  input  wire        s01_ahb4_hmastlock,
  input  wire        s01_ahb4_hready,
  output wire        s01_ahb4_hreadyout,
  output wire        s01_ahb4_hresp,

  // AHB4 slave interface 2
  input  wire        s02_ahb4_hsel,
  input  wire [63:0] s02_ahb4_haddr,
  input  wire [63:0] s02_ahb4_hwdata,
  output wire [63:0] s02_ahb4_hrdata,
  input  wire        s02_ahb4_hwrite,
  input  wire [ 2:0] s02_ahb4_hsize,
  input  wire [ 2:0] s02_ahb4_hburst,
  input  wire [ 3:0] s02_ahb4_hprot,
  input  wire [ 1:0] s02_ahb4_htrans,
  input  wire        s02_ahb4_hmastlock,
  input  wire        s02_ahb4_hready,
  output wire        s02_ahb4_hreadyout,
  output wire        s02_ahb4_hresp,

  // AHB4 slave interface 3
  input  wire        s03_ahb4_hsel,
  input  wire [63:0] s03_ahb4_haddr,
  input  wire [63:0] s03_ahb4_hwdata,
  output wire [63:0] s03_ahb4_hrdata,
  input  wire        s03_ahb4_hwrite,
  input  wire [ 2:0] s03_ahb4_hsize,
  input  wire [ 2:0] s03_ahb4_hburst,
  input  wire [ 3:0] s03_ahb4_hprot,
  input  wire [ 1:0] s03_ahb4_htrans,
  input  wire        s03_ahb4_hmastlock,
  input  wire        s03_ahb4_hready,
  output wire        s03_ahb4_hreadyout,
  output wire        s03_ahb4_hresp,

  // AHB4 slave interface 4
  input  wire        s04_ahb4_hsel,
  input  wire [63:0] s04_ahb4_haddr,
  input  wire [63:0] s04_ahb4_hwdata,
  output wire [63:0] s04_ahb4_hrdata,
  input  wire        s04_ahb4_hwrite,
  input  wire [ 2:0] s04_ahb4_hsize,
  input  wire [ 2:0] s04_ahb4_hburst,
  input  wire [ 3:0] s04_ahb4_hprot,
  input  wire [ 1:0] s04_ahb4_htrans,
  input  wire        s04_ahb4_hmastlock,
  input  wire        s04_ahb4_hready,
  output wire        s04_ahb4_hreadyout,
  output wire        s04_ahb4_hresp,

  // AHB4 slave interface 5
  input  wire        s05_ahb4_hsel,
  input  wire [63:0] s05_ahb4_haddr,
  input  wire [63:0] s05_ahb4_hwdata,
  output wire [63:0] s05_ahb4_hrdata,
  input  wire        s05_ahb4_hwrite,
  input  wire [ 2:0] s05_ahb4_hsize,
  input  wire [ 2:0] s05_ahb4_hburst,
  input  wire [ 3:0] s05_ahb4_hprot,
  input  wire [ 1:0] s05_ahb4_htrans,
  input  wire        s05_ahb4_hmastlock,
  input  wire        s05_ahb4_hready,
  output wire        s05_ahb4_hreadyout,
  output wire        s05_ahb4_hresp,

  // AHB4 slave interface 6
  input  wire        s06_ahb4_hsel,
  input  wire [63:0] s06_ahb4_haddr,
  input  wire [63:0] s06_ahb4_hwdata,
  output wire [63:0] s06_ahb4_hrdata,
  input  wire        s06_ahb4_hwrite,
  input  wire [ 2:0] s06_ahb4_hsize,
  input  wire [ 2:0] s06_ahb4_hburst,
  input  wire [ 3:0] s06_ahb4_hprot,
  input  wire [ 1:0] s06_ahb4_htrans,
  input  wire        s06_ahb4_hmastlock,
  input  wire        s06_ahb4_hready,
  output wire        s06_ahb4_hreadyout,
  output wire        s06_ahb4_hresp,

  // AHB4 slave interface 7
  input  wire        s07_ahb4_hsel,
  input  wire [63:0] s07_ahb4_haddr,
  input  wire [63:0] s07_ahb4_hwdata,
  output wire [63:0] s07_ahb4_hrdata,
  input  wire        s07_ahb4_hwrite,
  input  wire [ 2:0] s07_ahb4_hsize,
  input  wire [ 2:0] s07_ahb4_hburst,
  input  wire [ 3:0] s07_ahb4_hprot,
  input  wire [ 1:0] s07_ahb4_htrans,
  input  wire        s07_ahb4_hmastlock,
  input  wire        s07_ahb4_hready,
  output wire        s07_ahb4_hreadyout,
  output wire        s07_ahb4_hresp
);

  peripheral_mpram_ahb4 u_peripheral (  // Gather the eight packaged interface instances into indexed bus connections.
    .hreset_n(HRESETn),
    .hclk(HCLK),
    .hsel({
      s07_ahb4_hsel,
      s06_ahb4_hsel,
      s05_ahb4_hsel,
      s04_ahb4_hsel,
      s03_ahb4_hsel,
      s02_ahb4_hsel,
      s01_ahb4_hsel,
      s00_ahb4_hsel
    }),
    .haddr({
      s07_ahb4_haddr,
      s06_ahb4_haddr,
      s05_ahb4_haddr,
      s04_ahb4_haddr,
      s03_ahb4_haddr,
      s02_ahb4_haddr,
      s01_ahb4_haddr,
      s00_ahb4_haddr
    }),
    .hwdata({
      s07_ahb4_hwdata,
      s06_ahb4_hwdata,
      s05_ahb4_hwdata,
      s04_ahb4_hwdata,
      s03_ahb4_hwdata,
      s02_ahb4_hwdata,
      s01_ahb4_hwdata,
      s00_ahb4_hwdata
    }),
    .hrdata({
      s07_ahb4_hrdata,
      s06_ahb4_hrdata,
      s05_ahb4_hrdata,
      s04_ahb4_hrdata,
      s03_ahb4_hrdata,
      s02_ahb4_hrdata,
      s01_ahb4_hrdata,
      s00_ahb4_hrdata
    }),
    .hwrite({
      s07_ahb4_hwrite,
      s06_ahb4_hwrite,
      s05_ahb4_hwrite,
      s04_ahb4_hwrite,
      s03_ahb4_hwrite,
      s02_ahb4_hwrite,
      s01_ahb4_hwrite,
      s00_ahb4_hwrite
    }),
    .hsize({
      s07_ahb4_hsize,
      s06_ahb4_hsize,
      s05_ahb4_hsize,
      s04_ahb4_hsize,
      s03_ahb4_hsize,
      s02_ahb4_hsize,
      s01_ahb4_hsize,
      s00_ahb4_hsize
    }),
    .hburst({
      s07_ahb4_hburst,
      s06_ahb4_hburst,
      s05_ahb4_hburst,
      s04_ahb4_hburst,
      s03_ahb4_hburst,
      s02_ahb4_hburst,
      s01_ahb4_hburst,
      s00_ahb4_hburst
    }),
    .hprot({
      s07_ahb4_hprot,
      s06_ahb4_hprot,
      s05_ahb4_hprot,
      s04_ahb4_hprot,
      s03_ahb4_hprot,
      s02_ahb4_hprot,
      s01_ahb4_hprot,
      s00_ahb4_hprot
    }),
    .htrans({
      s07_ahb4_htrans,
      s06_ahb4_htrans,
      s05_ahb4_htrans,
      s04_ahb4_htrans,
      s03_ahb4_htrans,
      s02_ahb4_htrans,
      s01_ahb4_htrans,
      s00_ahb4_htrans
    }),
    .hmastlock({
      s07_ahb4_hmastlock,
      s06_ahb4_hmastlock,
      s05_ahb4_hmastlock,
      s04_ahb4_hmastlock,
      s03_ahb4_hmastlock,
      s02_ahb4_hmastlock,
      s01_ahb4_hmastlock,
      s00_ahb4_hmastlock
    }),
    .hready({
      s07_ahb4_hready,
      s06_ahb4_hready,
      s05_ahb4_hready,
      s04_ahb4_hready,
      s03_ahb4_hready,
      s02_ahb4_hready,
      s01_ahb4_hready,
      s00_ahb4_hready
    }),
    .hreadyout({
      s07_ahb4_hreadyout,
      s06_ahb4_hreadyout,
      s05_ahb4_hreadyout,
      s04_ahb4_hreadyout,
      s03_ahb4_hreadyout,
      s02_ahb4_hreadyout,
      s01_ahb4_hreadyout,
      s00_ahb4_hreadyout
    }),
    .hresp({
      s07_ahb4_hresp,
      s06_ahb4_hresp,
      s05_ahb4_hresp,
      s04_ahb4_hresp,
      s03_ahb4_hresp,
      s02_ahb4_hresp,
      s01_ahb4_hresp,
      s00_ahb4_hresp
    })
  );

endmodule
