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
//              UVM BFM Driver Class                                          //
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

// Wishbone test component. Drive queued requests on the bus interface.
class peripheral_uvm_driver extends uvm_driver #(peripheral_uvm_sequence_item);
  `uvm_component_utils(peripheral_uvm_driver)
  // Virtual handle for accessing the physical bus signals.
  virtual peripheral_design_if vif;

  // Register the instance name and parent with UVM.
  function new(input string name = "peripheral_uvm_driver",  // Instance name in the UVM hierarchy.
               input uvm_component parent = null);  // Component that owns this instance.
    super.new(name, parent);
  endfunction

  // Retrieve the virtual interface used to drive requests.
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal(get_type_name(), "Virtual interface not set")
  endfunction

  // Fetch and drive each request in arrival order.
  task run_phase(uvm_phase phase);
    // Transaction currently being processed.
    peripheral_uvm_sequence_item tr;
    forever begin
      seq_item_port.get_next_item(tr);
      @(negedge vif.wb_clk_i);
      vif.wb_adr_i = tr.addr;
      vif.wb_dat_i = tr.wdata;
      vif.wb_sel_i = tr.strb;
      vif.wb_we_i  = tr.is_write;
      vif.wb_cyc_i = 1'b1;
      vif.wb_stb_i = 1'b1;
      vif.wb_cti_i = tr.cti;
      vif.wb_bte_i = tr.bte;
      @(posedge vif.wb_clk_i);
      while (vif.wb_ack_o !== 1'b1 && vif.wb_err_o !== 1'b1) @(posedge vif.wb_clk_i);
      @(negedge vif.wb_clk_i);
      vif.wb_stb_i = 1'b0;
      if (tr.cti == CTI_CLASSIC || tr.cti == CTI_END_OF_BURST) begin
        vif.wb_cyc_i = 1'b0;
        vif.wb_cti_i = CTI_CLASSIC;
        vif.wb_bte_i = BTE_LINEAR;
      end
      @(posedge vif.wb_clk_i);
      seq_item_port.item_done();
    end
  endtask
endclass
