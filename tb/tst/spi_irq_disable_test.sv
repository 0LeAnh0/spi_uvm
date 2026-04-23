//***************************************************************************************************************
// Directed regression that verifies no interrupt is asserted when bit_ie is forced low.
//***************************************************************************************************************
class spi_irq_disable_test extends spi_demo_test;

  `uvm_component_utils(spi_irq_disable_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_irq_disable_test";
  endfunction

  virtual function void configure_sequences();
    super.configure_sequences();
    apb_demo_seq.mode_override = 0;
    apb_demo_seq.num_chars_list = '{32,65,96,128};
    apb_demo_seq.loop_count = apb_demo_seq.num_chars_list.size();
    apb_demo_seq.use_bit_ie_override = 1;
    apb_demo_seq.bit_ie_override = 0;
    spi_demo_seq.loop_count = apb_demo_seq.loop_count;
  endfunction

endclass
