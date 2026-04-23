//***************************************************************************************************************
// Coverage-oriented test that focuses on SPI CSR programming space.
// It exercises control/divider/SS writes and readbacks across a matrix of
// modes, lengths, divider values, and interrupt settings without relying on
// a full serial transfer for every combination.
//***************************************************************************************************************
class spi_program_cov_test extends spi_base_test;

  `uvm_component_utils(spi_program_cov_test)

  string my_name;

  typedef rst_seq #(spi_tlm,spi_tlm) rst_seq_t;
  rst_seq_t rst_seq;
  typedef apb_program_cov_seq #(spi_tlm,spi_tlm) apb_program_cov_seq_t;
  apb_program_cov_seq_t apb_program_cov_seq;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_program_cov_test";
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    rst_seq = rst_seq_t::type_id::create("rst_seq");
    apb_program_cov_seq = apb_program_cov_seq_t::type_id::create("apb_program_cov_seq");

    apb_program_cov_seq.mode_list = '{
      0,1,2,3,
      0,1,2,3,
      0,1,2,3
    };
    apb_program_cov_seq.num_chars_list = '{
      1,32,33,64,
      65,96,97,128,
      7,15,48,111
    };
    apb_program_cov_seq.divider_list = '{
      0,1,2,4,
      8,16,32,64,
      3,5,12,48
    };
    apb_program_cov_seq.bit_ie_list = '{
      1,0,1,0,
      0,1,0,1,
      1,0,1,0
    };
    apb_program_cov_seq.ss_value_list = '{
      8'h01,8'h00,8'h03,8'h01,
      8'h00,8'h01,8'h07,8'h01,
      8'h00,8'h03,8'h01,8'h05
    };
    apb_program_cov_seq.loop_count = apb_program_cov_seq.mode_list.size();
  endfunction

  task run_phase(uvm_phase phase);
    `uvm_info(my_name, "Running SPI programming coverage test", UVM_NONE)

    uvm_test_done.set_drain_time(this,10);
    phase.raise_objection(this, "Objection raised by spi_program_cov_test");

    rst_seq.start(env_h.apb_agent_0.sequencer,null);
    apb_program_cov_seq.start(env_h.apb_agent_0.sequencer,null);

    phase.drop_objection(this, "Objection dropped by spi_program_cov_test");
  endtask

endclass
