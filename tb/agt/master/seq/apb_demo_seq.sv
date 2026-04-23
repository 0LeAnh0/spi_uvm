//***************************************************************************************************************
// Author: Van Le
// vanleatwork@yahoo.com
// Phone: VN: 0396221156, US: 5125841843
//***************************************************************************************************************
class apb_demo_seq #(type REQ = uvm_sequence_item, type RSP = uvm_sequence_item) extends base_seq #(REQ,RSP);

  `uvm_object_param_utils(apb_demo_seq #(REQ,RSP))
  
  string my_name;
   
  integer drain_time = 10;
  int unsigned loop_count = 4;
  bit use_mode_override = 1;
  int unsigned mode_override = 0;
  int unsigned mode_list[$];
  int unsigned num_chars_list[$];
  bit use_divider_override = 0;
  int unsigned divider_override = 0;
  int unsigned divider_list[$];
  bit use_bit_ie_override = 0;
  bit bit_ie_override = 1;
  
	function new(string name="");
    super.new(name);
		my_name = name;
  endfunction

  function int unsigned get_loop_count();
    int unsigned planned_loops;

    planned_loops = loop_count;
    if (mode_list.size() > 0) begin
      if ((planned_loops != 0) && (planned_loops != mode_list.size())) begin
        `uvm_fatal(my_name,
          $psprintf("loop_count=%0d does not match mode_list size=%0d",planned_loops,mode_list.size()))
      end
      planned_loops = mode_list.size();
    end
    if (num_chars_list.size() > 0) begin
      if ((planned_loops != 0) && (planned_loops != num_chars_list.size())) begin
        `uvm_fatal(my_name,
          $psprintf("loop_count=%0d does not match num_chars_list size=%0d",
                    planned_loops,num_chars_list.size()))
      end
      planned_loops = num_chars_list.size();
    end
    if (divider_list.size() > 0) begin
      if ((planned_loops != 0) && (planned_loops != divider_list.size())) begin
        `uvm_fatal(my_name,
          $psprintf("loop_count=%0d does not match divider_list size=%0d",
                    planned_loops,divider_list.size()))
      end
      planned_loops = divider_list.size();
    end
    if (planned_loops == 0) begin
      planned_loops = 4;
    end
    return planned_loops;
  endfunction

  task configure_iteration(int unsigned iter_idx);
    int current_mode;
    int current_divider;

    current_mode = -1;
    current_divider = -1;
    if (mode_list.size() > 0) begin
      current_mode = mode_list[iter_idx];
    end else if (use_mode_override) begin
      current_mode = mode_override;
    end

    if (current_mode >= 0) begin
      assert(spi_cfg_h.randomize() with {
        mode == current_mode;
        max_loop == loop_count;
      });
    end else begin
      assert(spi_cfg_h.randomize() with {max_loop == loop_count;});
    end

    if (num_chars_list.size() > 0) begin
      spi_cfg_h.num_chars = num_chars_list[iter_idx];
    end
    if (divider_list.size() > 0) begin
      current_divider = divider_list[iter_idx];
    end else if (use_divider_override) begin
      current_divider = divider_override;
    end
    if (current_divider >= 0) begin
      spi_cfg_h.divider = current_divider[15:0];
    end
    if (use_bit_ie_override) begin
      spi_cfg_h.bit_ie = bit_ie_override;
    end

    spi_cfg_h.max_loop = loop_count;
    spi_cfg_h.set_mask();
    if (spi_cfg_h.bit_ie == 1'b1) begin
      spi_cfg_h.expected_irq_cnt++;
    end

    `uvm_info(my_name,
      $psprintf("iter=%0d mode=%0d num_chars=%0d num_dwords=%0d divider=%0d bit_ie=%0d",
                iter_idx,spi_cfg_h.mode,spi_cfg_h.num_chars,spi_cfg_h.num_dwords,
                spi_cfg_h.divider,spi_cfg_h.bit_ie),
      UVM_NONE)
    ->spi_cfg_h.sample_e;
    spi_cfg_h.print();
  endtask

	// Write to all four Tx regs
	task write_tx_regs;
    REQ req_pkt;
    RSP rsp_pkt; 
		bit [31:0] temp_data;

		temp_data = 32'haaaaaaaa;
		// Write all four Tx registers
    for (int ii=0; ii<4; ii++) begin
      req_pkt = REQ::type_id::create($psprintf("req_pkt_id_%d",ii));
      req_pkt.addr = ii*4;
			req_pkt.wr_rd = 1;
			req_pkt.wdata = temp_data;
      temp_data = temp_data + 32'h11111111;
      wait_for_grant();
      send_request(req_pkt);
      get_response(rsp_pkt);
      uvm_report_info(my_name,$psprintf("Received reponse packet %x",rsp_pkt.addr));
    end
        
	endtask

	// Write to slave select reg
	task write_ss_reg;
    REQ req_pkt;
    RSP rsp_pkt; 

    req_pkt = REQ::type_id::create($psprintf("SS register"));
    req_pkt.addr = 24;
	  req_pkt.wr_rd = 1;
	  req_pkt.wdata = 1;
    wait_for_grant();
    send_request(req_pkt);
    get_response(rsp_pkt);

	endtask

	// Write to divider reg
	task write_divider_reg;
    REQ req_pkt;
    RSP rsp_pkt;

    req_pkt = REQ::type_id::create($psprintf("Divider register"));
    req_pkt.addr = 20;
    req_pkt.wr_rd = 1;
    req_pkt.wdata = spi_cfg_h.divider;
    wait_for_grant();
    send_request(req_pkt);
    get_response(rsp_pkt);
	endtask

	// Write to control reg to start transmission
	task write_ctl_reg(bit start = 1);
    REQ req_pkt;
    RSP rsp_pkt; 
		bit [31:0] ctl_data;
		bit bit_ass;
		bit bit_ie;
		bit bit_lsb;
		bit bit_txneg;
		bit bit_rxneg;
		bit bit_gobsy;
		bit [6:0] char_len;

		bit_ass   = spi_cfg_h.bit_ass;
		bit_ie    = spi_cfg_h.bit_ie;
		bit_lsb   = spi_cfg_h.bit_lsb;
		bit_txneg = spi_cfg_h.bit_txneg;
		bit_rxneg = spi_cfg_h.bit_rxneg;
		bit_gobsy = start ? spi_cfg_h.bit_gobsy : 1'b0;
		char_len  = spi_cfg_h.num_chars[6:0];
		ctl_data = {18'h0,bit_ass,bit_ie,bit_lsb,bit_txneg,bit_rxneg,bit_gobsy,1'b0,char_len};

	  // Write to control register to initiate the transmission
    req_pkt = REQ::type_id::create($psprintf("Control register"));
    req_pkt.addr = 16;
	  req_pkt.wr_rd = 1;
	  req_pkt.wdata = ctl_data;
    wait_for_grant();
    send_request(req_pkt);
    get_response(rsp_pkt);

	endtask

  function int unsigned get_pause_cycles();
    int unsigned transfer_cycles;
    int unsigned setup_cycles;

    // One SPI bit spans two half-periods, and each half-period lasts
    // divider+1 PCLK cycles. Add guard-band for APB and scoreboard activity.
    transfer_cycles = (spi_cfg_h.divider + 1) * spi_cfg_h.num_chars * 2;
    setup_cycles = 128 + (spi_cfg_h.num_dwords * 8);
    return transfer_cycles + setup_cycles;
  endfunction

	// Delay before reading the Rx regs
	task pause(integer pause_time);
    REQ req_pkt;
    RSP rsp_pkt; 

	  // Wait for a number of clocks
    req_pkt = REQ::type_id::create($psprintf("do_wait"));
  	req_pkt.do_wait = 1;
    req_pkt.num_wait = pause_time;
    wait_for_grant();
    send_request(req_pkt);
    get_response(rsp_pkt);
    uvm_report_info(my_name,$psprintf("Received reponse packet %x",rsp_pkt.addr));

	endtask

	// Read the Rx regs
	task read_rx_regs;
    REQ req_pkt;
    RSP rsp_pkt; 

		// Read registers
    for (int ii=0; ii<spi_cfg_h.num_dwords; ii++) begin
      req_pkt = REQ::type_id::create($psprintf("req_pkt_id_%d",ii));
      req_pkt.addr = ii*4;
			req_pkt.wr_rd = 0;
      wait_for_grant();
      send_request(req_pkt);
      get_response(rsp_pkt);
      uvm_report_info(my_name,$psprintf("Received reponse packet %x",rsp_pkt.addr));
    end
        
	endtask

	// Start the transmission max_loop times. Each time num_chars of bits are transmitted
	task body;
      
		super.body();
    loop_count = get_loop_count();
    spi_cfg_h.max_loop = loop_count;
      
		for (int ii=0; ii<loop_count; ii++) begin
      configure_iteration(ii);
      spi_cfg_h.sem.put(1);
			write_tx_regs();
			if (spi_cfg_h.bit_ass == 0) begin
				write_ss_reg();
			end
			write_divider_reg();
			spi_cfg_h.start_tx();
			write_ctl_reg(0); // Double-write: Stabilize len/config bits for pre-drive
			write_ctl_reg(1); // Double-write: Actually start the transfer
			pause(get_pause_cycles());
			read_rx_regs();
			spi_cfg_h.stop_tx();
		end

  endtask
   
endclass
