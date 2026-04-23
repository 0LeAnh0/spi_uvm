//***************************************************************************************************************
// Targeted configuration-space closure test.
// This test closes the remaining cfg_cov_grp gaps by:
//   - sweeping mode x num_chars with representative bins
//   - sweeping mode x divider with representative divider bins
//   - walking max_loop from 1 to 16 across repeated sequence launches
// Unlike the APB-only programming closure test, this one keeps the full
// data-path active so cfg_cov_grp reflects realistic transfer scenarios.
//***************************************************************************************************************
class spi_cfg_cov_closure_test extends spi_demo_test;

  `uvm_component_utils(spi_cfg_cov_closure_test)

  int unsigned cfg_num_chars_reps[$];
  int unsigned cfg_divider_reps[$];

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_cfg_cov_closure_test";
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    cfg_num_chars_reps = '{
      1,2,32,33,34,64,65,66,96,97,98,128
    };
    cfg_divider_reps = '{
      0,1,2,4,8,16,32,64
    };
  endfunction

  task load_cfg_cov_batch(int unsigned batch_loop_count,
                          inout int unsigned scenario_cursor);
    int unsigned scenario_idx;
    int unsigned mode_idx;
    int unsigned num_idx;

    apb_demo_seq.use_mode_override = 0;
    apb_demo_seq.mode_list.delete();
    apb_demo_seq.num_chars_list.delete();
    apb_demo_seq.use_divider_override = 0;
    apb_demo_seq.divider_list.delete();
    apb_demo_seq.use_bit_ie_override = 1;
    apb_demo_seq.bit_ie_override = 1;

    for (int unsigned iter_idx = 0; iter_idx < batch_loop_count; iter_idx++) begin
      scenario_idx = scenario_cursor % (4 * cfg_num_chars_reps.size());
      mode_idx = scenario_idx / cfg_num_chars_reps.size();
      num_idx = scenario_idx % cfg_num_chars_reps.size();

      apb_demo_seq.mode_list.push_back(mode_idx);
      apb_demo_seq.num_chars_list.push_back(cfg_num_chars_reps[num_idx]);
      apb_demo_seq.divider_list.push_back(
        cfg_divider_reps[(num_idx + mode_idx) % cfg_divider_reps.size()]);

      scenario_cursor++;
    end

    apb_demo_seq.loop_count = batch_loop_count;
    spi_demo_seq.loop_count = batch_loop_count;

    `uvm_info(my_name,
      $psprintf("cfg_cov batch max_loop=%0d scenarios=%0d next_cursor=%0d",
                batch_loop_count, batch_loop_count, scenario_cursor),
      UVM_NONE)
  endtask

  task run_phase(uvm_phase phase);
    int unsigned scenario_cursor;

    `uvm_info(my_name, "Running targeted SPI cfg coverage closure test", UVM_NONE)

    uvm_test_done.set_drain_time(this,10);
    phase.raise_objection(this, "Objection raised by spi_cfg_cov_closure_test");

    scenario_cursor = 0;
    rst_seq.start(env_h.apb_agent_0.sequencer,null);

    for (int unsigned batch_loop_count = 1; batch_loop_count <= 16; batch_loop_count++) begin
      load_cfg_cov_batch(batch_loop_count, scenario_cursor);
      fork
        apb_demo_seq.start(env_h.apb_agent_0.sequencer,null);
        spi_demo_seq.start(env_h.spi_agent_0.sequencer,null);
      join
    end

    phase.drop_objection(this, "Objection dropped by spi_cfg_cov_closure_test");
  endtask

endclass
