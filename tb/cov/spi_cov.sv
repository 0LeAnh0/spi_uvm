//***************************************************************************************************************
// Author: Van Le
// vanleatwork@yahoo.com
// Phone: VN: 0396221156, US: 5125841843
// This class provides coverage for the REQ transactions. 
// To view coverage data, use the command
//    vsim -viewcov <filename>.ucdb
//***************************************************************************************************************
`uvm_analysis_imp_decl(_wr)
`uvm_analysis_imp_decl(_rd)

class spi_cov extends uvm_component;

  `uvm_component_utils(spi_cov)

  string   my_name;

  uvm_analysis_imp_wr #(spi_tlm,spi_cov) wr_imp;
  uvm_analysis_imp_rd #(spi_tlm,spi_cov) rd_imp;

  bit wr_rd;
  bit [31:0] addr;
  bit [31:0] wdata;
  bit [7:0] ctrl_char_len;
  bit ctrl_ass;
  bit ctrl_ie;
  bit ctrl_lsb;
  bit ctrl_txneg;
  bit ctrl_rxneg;
  bit [15:0] divider_val;
  bit [7:0] ss_val;
 
  //
  // covergroup is a user-defined construct. It can be declared outside or inside a class declaration.
  // Declaring it inside a class makes the code easier to read.
  // Here we are interested in monitoring coverage of the address and transaction types for all tlm transactions.
  //
  covergroup spi_cov_grp;
    addr_cov: coverpoint addr {
      bins tx_regs[] = {32'h0,32'h4,32'h8,32'hc};
      bins ctrl_reg = {32'h10};
      bins div_reg  = {32'h14};
      bins ss_reg   = {32'h18};
    }
    wr_rd_cov: coverpoint wr_rd {
      bins read_cmd  = {0};
      bins write_cmd = {1};
    }
    addr_x_wr_rd: cross addr_cov, wr_rd_cov;
  endgroup

  covergroup ctrl_prog_cov_grp;
    ctrl_char_len_cov: coverpoint ctrl_char_len {
      bins value_1   = {1};
      bins value_32  = {32};
      bins value_33  = {33};
      bins value_64  = {64};
      bins value_65  = {65};
      bins value_96  = {96};
      bins value_97  = {97};
      bins value_128 = {128};
      bins other[]   = {[2:31],[34:63],[66:95],[98:127]};
    }
    ctrl_ass_cov: coverpoint ctrl_ass { bins values[] = {0,1}; }
    ctrl_ie_cov: coverpoint ctrl_ie { bins values[] = {0,1}; }
    ctrl_lsb_cov: coverpoint ctrl_lsb { bins values[] = {0,1}; }
    ctrl_txneg_cov: coverpoint ctrl_txneg { bins values[] = {0,1}; }
    ctrl_rxneg_cov: coverpoint ctrl_rxneg { bins values[] = {0,1}; }
    ctrl_cross: cross ctrl_ass_cov, ctrl_ie_cov, ctrl_lsb_cov, ctrl_txneg_cov, ctrl_rxneg_cov;
    ctrl_len_x_ie: cross ctrl_char_len_cov, ctrl_ie_cov;
  endgroup

  covergroup divider_prog_cov_grp;
    divider_cov: coverpoint divider_val {
      bins bypass = {0};
      bins low[]  = {1,2,4};
      bins mid[]  = {8,16};
      bins high[] = {32,64};
      bins others = default;
    }
  endgroup

  covergroup ss_prog_cov_grp;
    ss_cov: coverpoint ss_val {
      bins single_slave = {8'h01};
      bins zero_value   = {8'h00};
      bins other_values = {[8'h02:8'hff]};
    }
  endgroup
  
  function new(string name, uvm_component parent);
    super.new(name,parent);
    spi_cov_grp = new;  // can't do this in build
    ctrl_prog_cov_grp = new;
    divider_prog_cov_grp = new;
    ss_prog_cov_grp = new;
  endfunction
 
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    my_name = get_name();
    wr_imp = new("wr_imp",this);
    rd_imp = new("rd_imp",this);
  endfunction

  function void sample_pkt(spi_tlm cov_pkt);
    addr = cov_pkt.addr;
    wr_rd = cov_pkt.wr_rd;
    wdata = cov_pkt.wdata;
    spi_cov_grp.sample();

    if ((wr_rd == 1'b1) && (addr == 32'h10)) begin
      ctrl_ass = wdata[13];
      ctrl_ie = wdata[12];
      ctrl_lsb = wdata[11];
      ctrl_txneg = wdata[10];
      ctrl_rxneg = wdata[9];
      ctrl_char_len = (wdata[6:0] == 7'd0) ? 8'd128 : {1'b0, wdata[6:0]};
      ctrl_prog_cov_grp.sample();
    end

    if ((wr_rd == 1'b1) && (addr == 32'h14)) begin
      divider_val = wdata[15:0];
      divider_prog_cov_grp.sample();
    end

    if ((wr_rd == 1'b1) && (addr == 32'h18)) begin
      ss_val = wdata[7:0];
      ss_prog_cov_grp.sample();
    end
  endfunction

  function void write_wr(spi_tlm cov_pkt);
    sample_pkt(cov_pkt);
  endfunction

  function void write_rd(spi_tlm cov_pkt);
    sample_pkt(cov_pkt);
  endfunction
  
  task run_phase(uvm_phase phase);
  endtask
  
endclass
