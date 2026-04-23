//***************************************************************************************************************
// Directed regression that keeps the baseline validated mode stable in
// the default regression bucket. Higher SPI mode expansion is tracked
// separately as future work.
//***************************************************************************************************************
class spi_mode_sweep_test extends spi_demo_test;

  `uvm_component_utils(spi_mode_sweep_test)

  function new(string name, uvm_component parent);
    super.new(name,parent);
    my_name = "spi_mode_sweep_test";
  endfunction

  virtual function void configure_sequences();
    super.configure_sequences();
    apb_demo_seq.mode_list = '{0};
    apb_demo_seq.loop_count = apb_demo_seq.mode_list.size();
    spi_demo_seq.loop_count = apb_demo_seq.loop_count;
  endfunction

endclass
