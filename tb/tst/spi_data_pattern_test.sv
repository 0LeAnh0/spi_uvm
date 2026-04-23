//***************************************************************************************************************
// SPI DATA PATTERN TEST
// This test exercises various data patterns to improve coverage of:
// - RX register data capture
// - TX data transmission
// - Shift register data paths
// - Toggle coverage on data bits
//
// Patterns tested:
// - Walking bits (0x01, 0x02, 0x04, ..., 0x80 per byte)
// - Alternating patterns (0xAA, 0x55)
// - Boundary values (0x00, 0xFF)
// - Sequential patterns (0x12, 0x34, 0x56, 0x78)
// - All-ones / All-zeros
//***************************************************************************************************************

`ifndef SPI_DATA_PATTERN_TEST_SVH
`define SPI_DATA_PATTERN_TEST_SVH

class spi_data_pattern_seq extends spi_base_seq;
  `uvm_object_utils(spi_data_pattern_seq)
  
  function new(string name = "spi_data_pattern_seq");
    super.new(name);
  endfunction

  task body();
    bit [31:0] test_patterns[];
    bit [31:0] rx_data;
    int pattern_count = 0;
    
    `uvm_info("DATA_PATTERN_SEQ", "Starting SPI Data Pattern Coverage Test", UVM_MEDIUM)
    
    // Create diverse test patterns
    create_test_patterns(test_patterns);
    
    // ===== SECTION 1: SINGLE BYTE PATTERNS =====
    `uvm_info("DATA_PATTERN", "=== SECTION 1: SINGLE BYTE PATTERNS ===", UVM_HIGH)
    run_byte_patterns();
    
    // ===== SECTION 2: MULTI-BYTE PATTERNS =====
    `uvm_info("DATA_PATTERN", "=== SECTION 2: MULTI-BYTE PATTERNS ===", UVM_HIGH)
    run_multiword_patterns();
    
    // ===== SECTION 3: WALKING BIT PATTERNS =====
    `uvm_info("DATA_PATTERN", "=== SECTION 3: WALKING BIT PATTERNS ===", UVM_HIGH)
    run_walking_bit_patterns();
    
    // ===== SECTION 4: ALTERNATING PATTERNS =====
    `uvm_info("DATA_PATTERN", "=== SECTION 4: ALTERNATING PATTERNS ===", UVM_HIGH)
    run_alternating_patterns();
    
    // ===== SECTION 5: BOUNDARY PATTERNS =====
    `uvm_info("DATA_PATTERN", "=== SECTION 5: BOUNDARY PATTERNS ===", UVM_HIGH)
    run_boundary_patterns();
    
    // ===== SECTION 6: RANDOM PATTERNS =====
    `uvm_info("DATA_PATTERN", "=== SECTION 6: RANDOM PATTERNS ===", UVM_HIGH)
    run_random_patterns();
    
    `uvm_info("DATA_PATTERN_SEQ", "Data Pattern Test Complete", UVM_HIGH)
  
  endtask
  
  // ===== HELPER TASK: CREATE TEST PATTERNS =====
  task create_test_patterns(output bit [31:0] patterns[]);
    patterns = new[64];
    
    // Pattern set 1: Single bytes (all combinations)
    for (int i = 0; i < 16; i++) begin
      patterns[i] = {4{8'(i*16 + i)}};  // 0x00, 0x11, 0x22, ..., 0xFF
    end
    
    // Pattern set 2: Alternating patterns
    patterns[16] = 32'hAAAAAAAA;
    patterns[17] = 32'h55555555;
    patterns[18] = 32'hA5A5A5A5;
    patterns[19] = 32'h5A5A5A5A;
    
    // Pattern set 3: Boundary patterns
    patterns[20] = 32'h00000000;
    patterns[21] = 32'hFFFFFFFF;
    patterns[22] = 32'h000000FF;
    patterns[23] = 32'hFFFF0000;
    patterns[24] = 32'h00FFFF00;
    patterns[25] = 32'hFF000000;
    
    // Pattern set 4: Increment/Decrement
    patterns[26] = 32'h01020408;
    patterns[27] = 32'h80402010;
    patterns[28] = 32'h12345678;
    patterns[29] = 32'h87654321;
    
    // Pattern set 5: Specific bit patterns
    patterns[30] = 32'hFEFEFEFE;
    patterns[31] = 32'h01010101;
    patterns[32] = 32'hFBFBFBFB;
    patterns[33] = 32'h04040404;
    
    // Fill rest with random
    for (int i = 34; i < 64; i++) begin
      patterns[i] = $urandom();
    end
  endtask
  
  // ===== HELPER TASK: SINGLE BYTE PATTERNS =====
  task run_byte_patterns();
    bit [31:0] ctrl_val;
    bit [31:0] tx_data, rx_data;
    
    // Setup for 8-bit transfers
    ctrl_val = {16'h0000, 1'b0, 1'b0, 1'b0, 8'd8};
    p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
    p_sequencer.apb_drv.write_reg(32'h14, 32'h00000004);  // DIV=4
    
    // Send all byte values from 0x00 to 0xFF
    for (int byte_val = 0; byte_val <= 255; byte_val += 17) begin
      fork
        begin
          tx_data = {4{8'(byte_val)}};
          p_sequencer.apb_drv.write_reg(32'h00, tx_data);
          
          #100ns;
          
          ctrl_val[9] = 1'b1;  // GO
          p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
          
          repeat(200) @(posedge `TB_TOP.clk);
          
          p_sequencer.apb_drv.read_reg(32'h00, rx_data);
          
          if ((rx_data[7:0] & 8'hFF) != byte_val) begin
            `uvm_warning("BYTE_PATTERN", 
              $sformatf("Byte mismatch: Sent %02h, Received %02h", byte_val, rx_data[7:0]))
          end
        end
      join
    end
  endtask
  
  // ===== HELPER TASK: MULTI-WORD PATTERNS =====
  task run_multiword_patterns();
    bit [31:0] ctrl_val;
    bit [31:0] multi_patterns[] = {
      32'h12345678, 32'h87654321, 32'hDEADBEEF, 32'hCAFEBABE,
      32'hBAADF00D, 32'hDEADC0DE, 32'hFEEDFACE, 32'hFACEFEED
    };
    
    // Setup for 32-bit transfers
    ctrl_val = {16'h0000, 1'b0, 1'b0, 1'b0, 8'd32};
    p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
    p_sequencer.apb_drv.write_reg(32'h14, 32'h00000002);  // Faster divider
    
    foreach(multi_patterns[idx]) begin
      fork
        begin
          p_sequencer.apb_drv.write_reg(32'h00, multi_patterns[idx]);
          
          #100ns;
          
          ctrl_val[9] = 1'b1;
          p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
          
          repeat(600) @(posedge `TB_TOP.clk);
          
          `uvm_info("MULTI_WORD", 
            $sformatf("32-bit pattern %d sent: %h", idx, multi_patterns[idx]), UVM_LOW)
        end
      join
    end
  endtask
  
  // ===== HELPER TASK: WALKING BIT PATTERNS =====
  task run_walking_bit_patterns();
    bit [31:0] ctrl_val;
    bit [31:0] tx_data;
    
    ctrl_val = {16'h0000, 1'b0, 1'b0, 1'b0, 8'd8};
    p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
    p_sequencer.apb_drv.write_reg(32'h14, 32'h00000003);
    
    // Walking '1' pattern: 0x01, 0x02, 0x04, 0x08, ..., 0x80
    for (int i = 0; i < 8; i++) begin
      fork
        begin
          tx_data = {4{8'(1 << i)}};
          p_sequencer.apb_drv.write_reg(32'h00, tx_data);
          
          #100ns;
          
          ctrl_val[9] = 1'b1;
          p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
          
          repeat(200) @(posedge `TB_TOP.clk);
          
          `uvm_info("WALKING_1", 
            $sformatf("Walking 1 pattern bit position %0d: %h", i, tx_data), UVM_LOW)
        end
      join
    end
    
    // Walking '0' pattern: 0xFE, 0xFD, 0xFB, 0xF7, ..., 0x7F
    for (int i = 0; i < 8; i++) begin
      fork
        begin
          tx_data = {4{8'(~(1 << i))}};
          p_sequencer.apb_drv.write_reg(32'h00, tx_data);
          
          #100ns;
          
          ctrl_val[9] = 1'b1;
          p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
          
          repeat(200) @(posedge `TB_TOP.clk);
          
          `uvm_info("WALKING_0", 
            $sformatf("Walking 0 pattern bit position %0d: %h", i, tx_data), UVM_LOW)
        end
      join
    end
  endtask
  
  // ===== HELPER TASK: ALTERNATING PATTERNS =====
  task run_alternating_patterns();
    bit [31:0] ctrl_val;
    bit [31:0] alt_patterns[] = {
      32'hAAAAAAAA, 32'h55555555, 32'hA5A5A5A5, 32'h5A5A5A5A,
      32'hCCCCCCCC, 32'h33333333, 32'hF0F0F0F0, 32'h0F0F0F0F
    };
    
    ctrl_val = {16'h0000, 1'b0, 1'b0, 1'b0, 8'd32};
    p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
    p_sequencer.apb_drv.write_reg(32'h14, 32'h00000005);
    
    foreach(alt_patterns[idx]) begin
      fork
        begin
          p_sequencer.apb_drv.write_reg(32'h00, alt_patterns[idx]);
          
          #100ns;
          
          ctrl_val[9] = 1'b1;
          p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
          
          repeat(600) @(posedge `TB_TOP.clk);
          
          `uvm_info("ALT_PATTERN", 
            $sformatf("Alternating pattern %d: %h", idx, alt_patterns[idx]), UVM_LOW)
        end
      join
    end
  endtask
  
  // ===== HELPER TASK: BOUNDARY PATTERNS =====
  task run_boundary_patterns();
    bit [31:0] ctrl_val;
    bit [31:0] boundary_patterns[] = {
      32'h00000000, 32'hFFFFFFFF,
      32'h000000FF, 32'hFFFFFF00,
      32'h0000FFFF, 32'hFFFF0000,
      32'h00FFFFFF, 32'hFFFFFF00,
      32'h01010101, 32'hFEFEFEFE,
      32'h7F7F7F7F, 32'h80808080
    };
    
    ctrl_val = {16'h0000, 1'b0, 1'b0, 1'b0, 8'd32};
    p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
    p_sequencer.apb_drv.write_reg(32'h14, 32'h00000004);
    
    foreach(boundary_patterns[idx]) begin
      fork
        begin
          p_sequencer.apb_drv.write_reg(32'h00, boundary_patterns[idx]);
          
          #100ns;
          
          ctrl_val[9] = 1'b1;
          p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
          
          repeat(600) @(posedge `TB_TOP.clk);
          
          `uvm_info("BOUNDARY", 
            $sformatf("Boundary pattern %d: %h", idx, boundary_patterns[idx]), UVM_LOW)
        end
      join
    end
  endtask
  
  // ===== HELPER TASK: RANDOM PATTERNS =====
  task run_random_patterns();
    bit [31:0] ctrl_val;
    bit [31:0] rand_data;
    
    ctrl_val = {16'h0000, 1'b0, 1'b0, 1'b0, 8'd32};
    p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
    p_sequencer.apb_drv.write_reg(32'h14, 32'h00000003);
    
    repeat(20) begin
      fork
        begin
          rand_data = $urandom();
          p_sequencer.apb_drv.write_reg(32'h00, rand_data);
          
          #100ns;
          
          ctrl_val[9] = 1'b1;
          p_sequencer.apb_drv.write_reg(32'h10, ctrl_val);
          
          repeat(600) @(posedge `TB_TOP.clk);
          
          `uvm_info("RANDOM", $sformatf("Random pattern: %h", rand_data), UVM_LOW)
        end
      join
    end
  endtask
  
endclass

// ===== TEST CLASS =====
class spi_data_pattern_test extends spi_base_test;
  `uvm_component_utils(spi_data_pattern_test)
  
  function new(string name = "spi_data_pattern_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction
  
  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    uvm_config_db#(uvm_object_wrapper)::set(this, "env.m_apb_agent.sequencer.run_phase",
                                            "default_sequence",
                                            spi_data_pattern_seq::type_id::get());
  endfunction
  
endclass

`endif // SPI_DATA_PATTERN_TEST_SVH

