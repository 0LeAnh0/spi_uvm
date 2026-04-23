//***************************************************************************************************************
// Directed regression for key num_chars boundaries across 32-bit word packing transitions.
//***************************************************************************************************************
class spi_boundary_test extends spi_demo_test;

  `uvm_component_utils(spi_boundary_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_boundary_test";
  endfunction

  virtual function void configure_sequences();
    super.configure_sequences();
    apb_demo_seq.mode_override = 0;
    apb_demo_seq.num_chars_list = '{1,32,33,64,65,96,97,128};
    apb_demo_seq.loop_count = apb_demo_seq.num_chars_list.size();
    spi_demo_seq.loop_count = apb_demo_seq.loop_count;
  endfunction

endclass
