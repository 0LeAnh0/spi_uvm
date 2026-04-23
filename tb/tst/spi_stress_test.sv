//***************************************************************************************************************
// Short back-to-back regression that mixes num_chars and divider settings
// in the baseline validated mode.
//***************************************************************************************************************
class spi_stress_test extends spi_demo_test;

  `uvm_component_utils(spi_stress_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_stress_test";
  endfunction

  virtual function void configure_sequences();
    super.configure_sequences();
    apb_demo_seq.mode_list = '{0,0,0,0,0,0,0,0};
    apb_demo_seq.num_chars_list = '{7,32,65,96,15,128,33,64};
    apb_demo_seq.divider_list = '{0,1,2,4,0,8,2,16};
    apb_demo_seq.loop_count = apb_demo_seq.mode_list.size();
    spi_demo_seq.loop_count = apb_demo_seq.loop_count;
  endfunction

endclass
