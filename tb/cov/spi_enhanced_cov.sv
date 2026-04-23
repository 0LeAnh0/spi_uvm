//***************************************************************************************************************
// ENHANCED COVERAGE MODEL FOR SPI
// Simplified version with clean syntax
// - RX data patterns
// - TX data patterns
// - Status register coverage
//***************************************************************************************************************

class spi_enhanced_cov extends uvm_component;

  `uvm_component_utils(spi_enhanced_cov)

  // Coverage variables
  bit [31:0] rx_data;
  bit [31:0] tx_data;
  bit [7:0] status_reg;
  bit [7:0] ctrl_reg_bits;
  bit [15:0] divider_val;
  
  uvm_analysis_imp #(spi_tlm, spi_enhanced_cov) mon_imp;

  // ===== COVERGROUP 1: RX DATA PATTERNS =====
  covergroup rx_data_pattern_cov;
    rx_pattern: coverpoint rx_data {
      bins walking_bits_0 = {32'h00000001, 32'h00000002, 32'h00000004, 32'h00000008};
      bins walking_bits_1 = {32'h00000010, 32'h00000020, 32'h00000040, 32'h00000080};
      bins alternating_aa = {32'hAAAAAAAA};
      bins alternating_55 = {32'h55555555};
      bins all_zero = {32'h00000000};
      bins all_ones = {32'hFFFFFFFF};
      bins random_data = default;
    }
  endgroup

  // ===== COVERGROUP 2: TX DATA PATTERNS =====
  covergroup tx_data_pattern_cov;
    tx_pattern: coverpoint tx_data {
      bins zeros = {32'h00000000};
      bins ones = {32'hFFFFFFFF};
      bins aa_pattern = {32'hAAAAAAAA};
      bins pattern_55 = {32'h55555555};
      bins random_data = default;
    }
  endgroup

  // ===== COVERGROUP 3: STATUS REGISTER =====
  covergroup status_flag_cov;
    tip_bit: coverpoint status_reg[7] {
      bins idle = {0};
      bins active = {1};
    }
    busy_bit: coverpoint status_reg[6] {
      bins not_busy = {0};
      bins busy = {1};
    }
    int_bit: coverpoint status_reg[5] {
      bins no_int = {0};
      bins int_pending = {1};
    }
  endgroup

  // ===== COVERGROUP 4: CONTROL REGISTER =====
  covergroup ctrl_reg_cov;
    ctrl_byte: coverpoint ctrl_reg_bits {
      bins low_vals = {[8'h00:8'h7F]};
      bins high_vals = {[8'h80:8'hFF]};
    }
  endgroup

  // ===== COVERGROUP 5: DIVIDER VALUES =====
  covergroup divider_cov;
    divider_sweep: coverpoint divider_val {
      bins bypass = {16'h0000};
      bins slow = {16'h0001, 16'h0002, 16'h0004, 16'h0008};
      bins mid_speed = {16'h0010, 16'h0020, 16'h0040, 16'h0080};
      bins fast = {16'h0100, 16'h0200, 16'h0400, 16'h0800};
      bins other = default;
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    rx_data_pattern_cov = new;
    tx_data_pattern_cov = new;
    status_flag_cov = new;
    ctrl_reg_cov = new;
    divider_cov = new;
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    mon_imp = new("mon_imp", this);
  endfunction

  function void write(spi_tlm cov_pkt);
    // RX coverage
    if (cov_pkt.wr_rd == 1'b0) begin
      rx_data = cov_pkt.rdata;
      rx_data_pattern_cov.sample();
    end 
    // TX coverage
    else begin
      if (cov_pkt.addr == 32'h00 || cov_pkt.addr == 32'h04 ||
          cov_pkt.addr == 32'h08 || cov_pkt.addr == 32'h0C) begin
        tx_data = cov_pkt.wdata;
        tx_data_pattern_cov.sample();
      end
      
      if (cov_pkt.addr == 32'h08) begin
        status_reg = cov_pkt.wdata[7:0];
        status_flag_cov.sample();
      end
      
      if (cov_pkt.addr == 32'h10) begin
        ctrl_reg_bits = cov_pkt.wdata[7:0];
        ctrl_reg_cov.sample();
      end
      
      if (cov_pkt.addr == 32'h14) begin
        divider_val = cov_pkt.wdata[15:0];
        divider_cov.sample();
      end
    end
  endfunction

endclass

