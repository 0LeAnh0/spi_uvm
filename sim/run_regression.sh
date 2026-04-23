#!/bin/bash
#==========================================================================================
# SPI Coverage Regression Script for Git Bash
# Usage: ./run_regression.sh [coverage|run]
# Examples:
#   ./run_regression.sh coverage
#   ./run_regression.sh run
#==========================================================================================

MODE="${1:-coverage}"
QUESTA_ROOT="${QUESTA_ROOT:-D:/questasim}"
UVM_DPI_LIB="${UVM_DPI_LIB:-$QUESTA_ROOT/uvm-1.1d/win64/uvm_dpi}"
VOPT_TOP="vopt_top"
COVERAGE_DIR="coverage/regression"

# Test list
TESTS=(
  "spi_demo_test"
  "spi_mode_sweep_test"
  "spi_boundary_test"
  "spi_irq_disable_test"
  "spi_divider_sweep_test"
  "spi_stress_test"
  "spi_program_cov_test"
  "spi_ctrl_cov_closure_test"
  "spi_cfg_cov_closure_test"
  "spi_shift_corner_test"        # NEW
  "spi_data_pattern_test"        # NEW
)

# Verify vsim exists
if [ ! -f "$QUESTA_ROOT/win64/vsim.exe" ]; then
  echo "ERROR: vsim not found at $QUESTA_ROOT/win64/vsim.exe"
  exit 1
fi

# Clean coverage if running coverage mode
if [ "$MODE" = "coverage" ]; then
  echo "=== Cleaning previous coverage data ==="
  mkdir -p "$COVERAGE_DIR"
  rm -f "$COVERAGE_DIR"/*.ucdb
  rm -f "$COVERAGE_DIR/spi_regression_merged.ucdb"
  rm -f "$COVERAGE_DIR/spi_regression_coverage.txt"
fi

# Run tests
FAIL=0
for test in "${TESTS[@]}"; do
  echo ""
  if [ "$MODE" = "coverage" ]; then
    echo "===== Running coverage for $test ====="
    export UVCOV_FILE="$(pwd)/$COVERAGE_DIR/$test.ucdb"
    "$QUESTA_ROOT/win64/vsim.exe" \
      -sv_lib "$UVM_DPI_LIB" \
      -c -sv_seed random -coverage \
      "$VOPT_TOP" \
      -do cov.do \
      "+UVM_TESTNAME=$test"
  else
    echo "===== Running $test ====="
    "$QUESTA_ROOT/win64/vsim.exe" \
      -sv_lib "$UVM_DPI_LIB" \
      -c \
      "$VOPT_TOP" \
      -do sim.do \
      "+UVM_TESTNAME=$test"
  fi
  
  if [ $? -ne 0 ]; then
    FAIL=1
  fi
done

unset UVCOV_FILE

# Merge coverage if in coverage mode
if [ "$MODE" = "coverage" ] && [ $FAIL -eq 0 ]; then
  echo ""
  echo "=== Merging coverage databases ==="
  
  UCDB_FILES=$(ls "$COVERAGE_DIR"/*.ucdb 2>/dev/null | grep -v merged)
  
  if [ -n "$UCDB_FILES" ]; then
    "$QUESTA_ROOT/win64/vcover.exe" merge \
      "$COVERAGE_DIR/spi_regression_merged.ucdb" \
      $UCDB_FILES
    
    if [ $? -eq 0 ]; then
      echo "=== Generating coverage report ==="
      "$QUESTA_ROOT/win64/vcover.exe" report -details \
        "$COVERAGE_DIR/spi_regression_merged.ucdb" \
        > "$COVERAGE_DIR/spi_regression_coverage.txt"
      
      echo "Coverage report saved to: $COVERAGE_DIR/spi_regression_coverage.txt"
    fi
  fi
fi

exit $FAIL

