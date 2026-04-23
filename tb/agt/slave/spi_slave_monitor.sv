//***************************************************************************************************************
// Author: Van Le
// vanleatwork@yahoo.com
// Phone: VN: 0396221156, US: 5125841843
//***************************************************************************************************************
class spi_slave_monitor #(type PKT = uvm_sequence_item) extends uvm_monitor;

  `uvm_component_param_utils(spi_slave_monitor #(PKT))
  
  string   my_name;
  integer  clk_cnt;
  bit [127:0] rx;
  integer act_pkt_cnt;
  spi_cfg     spi_cfg_h;
  
  virtual interface spi_if       vif;
  virtual interface clk_rst_if clk_rst_vif;
  // todo:
  // change transaction type to sb_tlm
  uvm_analysis_port #(sb_tlm) act_spi_ap;
 
  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = name;
    act_spi_ap = new("act_spi_ap",this);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction
  
  function void connect_phase(uvm_phase phase);
     
    //
    // Getting the interface handle
    //
    if( !uvm_config_db #(virtual spi_if)::get(this,"","SPI_VIF",vif) ) begin
      `uvm_error(my_name, "Could not retrieve virtual spi_if");
    end
    if( !uvm_config_db #(virtual clk_rst_if)::get(this,"","CLK_RST_VIF",clk_rst_vif) ) begin
      `uvm_error(my_name, "Could not retrieve virtual clk_rst_if");
    end
    assert(uvm_resource_db #(spi_cfg)::read_by_name(get_full_name(),"SPI_CFG",spi_cfg_h)); 
  endfunction
  
  function void start_of_simulation_phase(uvm_phase phase);
    super.start_of_simulation_phase(phase);
  endfunction

  function void check_phase(uvm_phase phase);
  endfunction
   

	// Monitor and capture SPI data
  task monitoring_data;
    integer ii;
    sb_tlm act_pkt;
    // Local snapshots to avoid race with sequence updating spi_cfg_h mid-transfer
    int unsigned snap_num_chars;
    int unsigned snap_num_dwords;
    int unsigned snap_mode;
    bit          snap_bit_lsb;
    bit          snap_bit_rxneg;

    forever begin
      // Gate 1: wait for sequence to signal config is ready
      wait (spi_cfg_h.tx_done == 0);
      // Gate 2: wait for hardware CS activation
      wait (vif.ss_pad_o != '1);
      
      // Snapshot config to avoid corruption by the sequence mid-transfer
      snap_num_chars  = spi_cfg_h.num_chars;
      snap_num_dwords = spi_cfg_h.num_dwords;
      snap_mode       = spi_cfg_h.mode;
      snap_bit_lsb    = spi_cfg_h.bit_lsb;
      snap_bit_rxneg  = spi_cfg_h.bit_rxneg;
      
      `uvm_info(my_name, $psprintf("Capture @%0t mode=%0d num_chars=%0d dwords=%0d rxneg=%0d lsb=%0d",
                                   $time, snap_mode, snap_num_chars, snap_num_dwords, snap_bit_rxneg, snap_bit_lsb), UVM_HIGH)

      for (clk_cnt = 0; clk_cnt < snap_num_chars; clk_cnt++) begin
        if (snap_bit_rxneg == 0) @(posedge vif.sclk_pad_o);
        else                     @(negedge vif.sclk_pad_o);
        #1000;
        
        if (snap_bit_lsb == 1) rx[clk_cnt]                 = vif.mosi_pad_o;
        else                   rx[snap_num_chars-1-clk_cnt] = vif.mosi_pad_o;
      end

      `uvm_info(my_name, $psprintf("spi transfer complete, rx = %0x", rx), UVM_NONE)
      for (ii=0; ii<snap_num_dwords; ii++) begin
        act_pkt = sb_tlm::type_id::create($psprintf("act_pkt_0%d", act_pkt_cnt));
        act_pkt.mosi = rx[ii*32 +: 32];
        act_spi_ap.write(act_pkt);
        act_pkt_cnt++;
      end 
      clk_cnt = 0;
      act_pkt_cnt = 0;
      rx = 0;
      
      // Gate 3: wait for transfer to complete before next iteration
      // Use tx_done (not ss_pad_o) to avoid deadlock when ass=0 (mode 3)
      wait (spi_cfg_h.tx_done == 1);
    end
  endtask

	// Clear variables when reset is active
  task monitoring_rst;
    forever begin
      @(clk_rst_vif.rst);
      clk_cnt = 0;
      rx = 0;
      act_pkt_cnt = 0;
    end
  endtask

	// Verify that the DUT does not drive any extra SPI clock cycle
  task monitoring_clk_cnt_ss;
    forever begin
      @(posedge vif.sclk_pad_o);
      if (spi_cfg_h.tx_done == 0) begin
        spi_cfg_h.clk_cnt_ss++;
        if (spi_cfg_h.clk_cnt_ss > spi_cfg_h.num_chars) begin
          `uvm_error(my_name,$psprintf("clk_cnt_ss = %0d",spi_cfg_h.clk_cnt_ss))
	end
      end
    end
  endtask

  task run_phase(uvm_phase phase);
    forever begin
      // Wait for reset to be de-asserted
      wait (clk_rst_vif.rst == 1);
      `uvm_info(my_name, "Reset is complete, starting monitors", UVM_NONE)
      
      fork
        monitoring_data();
        monitoring_clk_cnt_ss();
        // Wait for reset to be asserted
        wait (clk_rst_vif.rst == 0);
      join_any
      
      disable fork;
      `uvm_info(my_name, "Reset asserted, stopping monitors", UVM_NONE)
      
      // Reset local state
      clk_cnt = 0;
      rx = 0;
      act_pkt_cnt = 0;
    end
  endtask
   
endclass
