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
//              Classes BFM Monitor Class                                     //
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

// Wishbone test component. Collect responses and pass observed transactions to the scoreboard.
class peripheral_monitor;
  // Virtual handle for accessing the physical bus signals.
  virtual peripheral_design_if vif;
  // Queue observations for the reference model.
  mailbox #(peripheral_transaction) monitor_to_scoreboard;

  // Bind the response queue and bus interface.
  function new(mailbox#(peripheral_transaction) monitor_to_scoreboard,  // Completed transfers awaiting comparison.
               virtual peripheral_design_if vif);  // Shared bus pins driven and sampled by the test.
    this.monitor_to_scoreboard = monitor_to_scoreboard;
    this.vif                   = vif;
  endfunction

  // Sample bus activity and publish completed transactions.
  task run();
    // Snapshot of a completed bus transaction.
    peripheral_transaction obs;
    forever begin
      @(posedge vif.wb_clk_i);
      if (!vif.wb_rst_i && vif.wb_cyc_i && vif.wb_stb_i && (vif.wb_ack_o || vif.wb_err_o)) begin
        obs          = new();
        obs.addr     = vif.wb_adr_i;
        obs.is_write = vif.wb_we_i;
        obs.strb     = vif.wb_sel_i;
        obs.cti      = vif.wb_cti_i;
        obs.bte      = vif.wb_bte_i;
        obs.wdata    = vif.wb_dat_i;
        obs.rdata    = vif.wb_dat_o;
        obs.err      = vif.wb_err_o;
        monitor_to_scoreboard.put(obs);
      end
    end
  endtask
endclass
