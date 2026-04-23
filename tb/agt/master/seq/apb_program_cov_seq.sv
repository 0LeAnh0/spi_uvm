//***************************************************************************************************************
// Coverage-oriented APB programming sequence.
// It exercises control/divider/SS programming and readback without depending on
// a full SPI transfer, which helps close CSR-style functional coverage safely.
//***************************************************************************************************************
class apb_program_cov_seq #(type REQ = uvm_sequence_item, type RSP = uvm_sequence_item) extends base_seq #(REQ,RSP);

  `uvm_object_param_utils(apb_program_cov_seq #(REQ,RSP))

  string my_name;

  int unsigned loop_count = 12;
  int unsigned cfg_max_loop = 0;
  int unsigned mode_list[$];
  int unsigned num_chars_list[$];
  int unsigned divider_list[$];
  bit          bit_ie_list[$];
  bit          bit_ass_list[$];
  bit          bit_lsb_list[$];
  bit          bit_txneg_list[$];
  bit          bit_rxneg_list[$];
  bit [7:0]    ss_value_list[$];

  function new(string name="");
    super.new(name);
    my_name = name;
  endfunction

  function int unsigned get_loop_count();
    int unsigned planned_loops;

    planned_loops = loop_count;
    if (mode_list.size() > 0) begin
      planned_loops = mode_list.size();
    end
    if ((num_chars_list.size() > 0) && (num_chars_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("num_chars_list size=%0d does not match loop_count=%0d",
                  num_chars_list.size(), planned_loops))
    end
    if ((divider_list.size() > 0) && (divider_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("divider_list size=%0d does not match loop_count=%0d",
                  divider_list.size(), planned_loops))
    end
    if ((bit_ie_list.size() > 0) && (bit_ie_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("bit_ie_list size=%0d does not match loop_count=%0d",
                  bit_ie_list.size(), planned_loops))
    end
    if ((bit_ass_list.size() > 0) && (bit_ass_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("bit_ass_list size=%0d does not match loop_count=%0d",
                  bit_ass_list.size(), planned_loops))
    end
    if ((bit_lsb_list.size() > 0) && (bit_lsb_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("bit_lsb_list size=%0d does not match loop_count=%0d",
                  bit_lsb_list.size(), planned_loops))
    end
    if ((bit_txneg_list.size() > 0) && (bit_txneg_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("bit_txneg_list size=%0d does not match loop_count=%0d",
                  bit_txneg_list.size(), planned_loops))
    end
    if ((bit_rxneg_list.size() > 0) && (bit_rxneg_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("bit_rxneg_list size=%0d does not match loop_count=%0d",
                  bit_rxneg_list.size(), planned_loops))
    end
    if ((ss_value_list.size() > 0) && (ss_value_list.size() != planned_loops)) begin
      `uvm_fatal(my_name,
        $psprintf("ss_value_list size=%0d does not match loop_count=%0d",
                  ss_value_list.size(), planned_loops))
    end
    return planned_loops;
  endfunction

  function int unsigned get_cfg_max_loop();
    if (cfg_max_loop > 0) begin
      return cfg_max_loop;
    end
    if (loop_count <= 16) begin
      return loop_count;
    end
    return 16;
  endfunction

  task write_reg(bit [31:0] addr, bit [31:0] data, string reg_name);
    REQ req_pkt;
    RSP rsp_pkt;

    req_pkt = REQ::type_id::create($psprintf("%s_wr", reg_name));
    req_pkt.addr = addr;
    req_pkt.wr_rd = 1'b1;
    req_pkt.wdata = data;
    wait_for_grant();
    send_request(req_pkt);
    get_response(rsp_pkt);
  endtask

  task read_reg(bit [31:0] addr, string reg_name);
    REQ req_pkt;
    RSP rsp_pkt;

    req_pkt = REQ::type_id::create($psprintf("%s_rd", reg_name));
    req_pkt.addr = addr;
    req_pkt.wr_rd = 1'b0;
    wait_for_grant();
    send_request(req_pkt);
    get_response(rsp_pkt);
  endtask

  task program_iteration(int unsigned iter_idx);
    int current_mode;
    bit [31:0] ctl_data;
    bit [7:0] current_num_chars;
    bit [15:0] current_divider;
    bit current_ie;
    bit current_ass;
    bit current_lsb;
    bit current_txneg;
    bit current_rxneg;
    bit [7:0] current_ss;
    bit [6:0] char_len;
    int unsigned current_cfg_max_loop;

    current_mode = mode_list[iter_idx];
    current_num_chars = num_chars_list[iter_idx][7:0];
    current_divider = divider_list[iter_idx][15:0];
    current_ie = bit_ie_list[iter_idx];
    current_ss = ss_value_list[iter_idx];
    current_cfg_max_loop = get_cfg_max_loop();

    assert(spi_cfg_h.randomize() with {
      mode == current_mode;
      max_loop == current_cfg_max_loop;
    });

    spi_cfg_h.num_chars = current_num_chars;
    spi_cfg_h.divider = current_divider;
    spi_cfg_h.bit_ie = current_ie;
    current_ass = (bit_ass_list.size() > 0) ? bit_ass_list[iter_idx] : spi_cfg_h.bit_ass;
    current_lsb = (bit_lsb_list.size() > 0) ? bit_lsb_list[iter_idx] : spi_cfg_h.bit_lsb;
    current_txneg = (bit_txneg_list.size() > 0) ? bit_txneg_list[iter_idx] : spi_cfg_h.bit_txneg;
    current_rxneg = (bit_rxneg_list.size() > 0) ? bit_rxneg_list[iter_idx] : spi_cfg_h.bit_rxneg;
    spi_cfg_h.bit_ass = current_ass;
    spi_cfg_h.bit_lsb = current_lsb;
    spi_cfg_h.bit_txneg = current_txneg;
    spi_cfg_h.bit_rxneg = current_rxneg;
    spi_cfg_h.bit_gobsy = 1'b0;
    spi_cfg_h.max_loop = current_cfg_max_loop;
    spi_cfg_h.expected_irq_cnt = 0;
    spi_cfg_h.set_mask();
    ->spi_cfg_h.sample_e;

    char_len = spi_cfg_h.num_chars[6:0];
    ctl_data = {18'h0,
                current_ass,
                current_ie,
                current_lsb,
                current_txneg,
                current_rxneg,
                spi_cfg_h.bit_gobsy,
                1'b0,
                char_len};

    `uvm_info(my_name,
      $psprintf("cov_iter=%0d mode=%0d num_chars=%0d divider=%0d bit_ie=%0d bit_ass=%0d bit_lsb=%0d bit_txneg=%0d bit_rxneg=%0d ss=0x%0h",
                iter_idx, spi_cfg_h.mode, spi_cfg_h.num_chars, spi_cfg_h.divider,
                current_ie, current_ass, current_lsb, current_txneg, current_rxneg, current_ss),
      UVM_LOW)

    write_reg(32'h14, {16'h0, spi_cfg_h.divider}, "divider");
    write_reg(32'h18, {24'h0, current_ss}, "ss");
    write_reg(32'h10, ctl_data, "ctrl");

    read_reg(32'h14, "divider");
    read_reg(32'h18, "ss");
    read_reg(32'h10, "ctrl");
  endtask

  task body;
    super.body();
    loop_count = get_loop_count();

    for (int ii=0; ii<loop_count; ii++) begin
      program_iteration(ii);
    end
  endtask

endclass
