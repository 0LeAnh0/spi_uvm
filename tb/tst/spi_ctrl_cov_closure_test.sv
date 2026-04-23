//***************************************************************************************************************
// Targeted control-programming coverage closure test.
// This test uses a deterministic APB-only programming matrix to close:
//   - all 32 combinations of control-bit cross coverage
//   - all 256 combinations of ctrl_char_len x bit_ie
// without depending on a full serial transfer for every sample.
//***************************************************************************************************************
class spi_ctrl_cov_closure_test extends spi_base_test;

  `uvm_component_utils(spi_ctrl_cov_closure_test)

  string my_name;

  typedef rst_seq #(spi_tlm,spi_tlm) rst_seq_t;
  rst_seq_t rst_seq;
  typedef apb_program_cov_seq #(spi_tlm,spi_tlm) apb_program_cov_seq_t;
  apb_program_cov_seq_t apb_program_cov_seq;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_ctrl_cov_closure_test";
  endfunction

  function void build_phase(uvm_phase phase);
    int unsigned pattern_idx;
    int unsigned divider_pattern[$];
    bit [7:0] ss_pattern[$];

    super.build_phase(phase);

    rst_seq = rst_seq_t::type_id::create("rst_seq");
    apb_program_cov_seq = apb_program_cov_seq_t::type_id::create("apb_program_cov_seq");

    divider_pattern = '{0,1,2,4,8,16,32,64,3,5,12,48};
    ss_pattern = '{8'h00,8'h01,8'h03,8'h05,8'h07};

    for (int current_ie = 0; current_ie < 2; current_ie++) begin
      for (int current_len = 1; current_len <= 128; current_len++) begin
        pattern_idx = (current_len - 1) % 16;

        apb_program_cov_seq.mode_list.push_back(pattern_idx % 4);
        apb_program_cov_seq.num_chars_list.push_back(current_len);
        apb_program_cov_seq.divider_list.push_back(
          divider_pattern[(current_len - 1) % divider_pattern.size()]);
        apb_program_cov_seq.bit_ie_list.push_back(current_ie);
        apb_program_cov_seq.bit_ass_list.push_back(pattern_idx[3]);
        apb_program_cov_seq.bit_lsb_list.push_back(pattern_idx[2]);
        apb_program_cov_seq.bit_txneg_list.push_back(pattern_idx[1]);
        apb_program_cov_seq.bit_rxneg_list.push_back(pattern_idx[0]);
        apb_program_cov_seq.ss_value_list.push_back(
          ss_pattern[(current_len - 1) % ss_pattern.size()]);
      end
    end

    apb_program_cov_seq.loop_count = apb_program_cov_seq.mode_list.size();
    apb_program_cov_seq.cfg_max_loop = 16;
  endfunction

  task run_phase(uvm_phase phase);
    `uvm_info(my_name, "Running targeted SPI control coverage closure test", UVM_NONE)

    uvm_test_done.set_drain_time(this,10);
    phase.raise_objection(this, "Objection raised by spi_ctrl_cov_closure_test");

    rst_seq.start(env_h.apb_agent_0.sequencer,null);
    apb_program_cov_seq.start(env_h.apb_agent_0.sequencer,null);

    phase.drop_objection(this, "Objection dropped by spi_ctrl_cov_closure_test");
  endtask

endclass
