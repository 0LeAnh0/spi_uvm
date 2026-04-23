//***************************************************************************************************************
// Author: Van Le
// vanleatwork@yahoo.com
// Phone: VN: 0396221156, US: 5125841843
//***************************************************************************************************************
//***************************************************************************************************************
// The test package provides a test layer between the top module and the environment. More than
// one test can be included here.
//***************************************************************************************************************
package spi_test_pkg;

   import uvm_pkg::*;
   import spi_env_pkg::*;
   import spi_cfg_pkg::*;
   import spi_tlm_pkg::*;
   import apb_seq_pkg::*;
   
   `include "uvm_macros.svh"  
   `include "spi_base_test.sv"
   //
   // All new tests must derive from base_test and must be listed here.
   // Each test is saved as one file
   //
   `include "spi_demo_test.sv"       // smoke test, mode 0
   `include "spi_mode_sweep_test.sv" // sweep validated modes 0/1
   `include "spi_boundary_test.sv"   // boundary values for num_chars
   `include "spi_irq_disable_test.sv"
   `include "spi_divider_sweep_test.sv"
   `include "spi_stress_test.sv"
   `include "spi_program_cov_test.sv"
   `include "spi_ctrl_cov_closure_test.sv"
   `include "spi_cfg_cov_closure_test.sv"
   // `include "spi_shift_corner_test.sv"    // TODO: Fix syntax errors
   // `include "spi_data_pattern_test.sv"    // TODO: Fix syntax errors
endpackage
