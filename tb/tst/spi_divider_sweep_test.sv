//***************************************************************************************************************
// Directed regression that sweeps key divider values while keeping the data pattern fixed.
//***************************************************************************************************************
class spi_divider_sweep_test extends spi_demo_test;

  `uvm_component_utils(spi_divider_sweep_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_divider_sweep_test";
  endfunction

  virtual function void configure_sequences();
    super.configure_sequences();
    apb_demo_seq.mode_override = 0;
    apb_demo_seq.num_chars_list = '{64,64,64,64,64,64};
    apb_demo_seq.divider_list = '{0,1,2,4,8,16};
    apb_demo_seq.loop_count = apb_demo_seq.divider_list.size();
    spi_demo_seq.loop_count = apb_demo_seq.loop_count;
  endfunction

endclass
