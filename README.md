# SPI UVM Verification Lab

## 1. Project overview

Project nay la UVM testbench cho SPI controller co APB frontdoor.
Muc tieu cua dot lam viec nay la dua testbench tu muc smoke/demo len muc mini-regression co cau truc, co coverage closure cho programming space, va co flow chay on dinh tren Questa 10.2 Windows/Git Bash.

## 2. Verification scope

Scope da duoc verify:

- APB register write/read flow
- TX programming va outbound `mosi` checking
- inbound `miso` drive va RX readback checking
- interrupt enable/disable behavior
- `num_chars` boundary behavior
- divider programming va timing sweep co y nghia
- back-to-back traffic o baseline mode
- CSR/programming space coverage closure cho `CTRL`, `DIVIDER`, `SS`

Scope chua exhaustive:

- full data-path closure cho mode 1/2/3
- reset chen giua transaction
- write-protection khi `tip` dang active
- detailed slave-select behavior closure
- assertion/SVA layer
- negative/error injection sau hon

## 3. Testbench architecture

Thu muc chinh:

- `dut/`: RTL SPI
- `inf/`: interface clock/reset, APB, SPI
- `tb/agt/`: APB/SPI agents
- `tb/chk/`: predictor va scoreboard
- `tb/cfg/`: config object va config coverage
- `tb/cov/`: APB programming coverage
- `tb/tst/`: test layer
- `sim/`: Makefile, do files, scripts, coverage artifacts

Kien truc verify hien tai:

- APB master agent program DUT qua frontdoor
- SPI agent/slave monitor quan sat `mosi` va drive `miso`
- predictor/scoreboard compare theo word 32-bit
- `spi_cfg` giu expectation va sampling event cho config coverage
- `spi_cov` dong transaction/programming coverage cho CSR space

## 4. Delivered improvements

### 4.1. Regression structure

Regression da duoc tach thanh cac bucket ro rang:

- smoke/data-path validation
- boundary va timing validation
- IRQ behavior validation
- stress/back-to-back validation
- programming-space coverage closure

### 4.2. Stable execution flow

Da fix cac diem tool-flow quan trong de chay on dinh tren Questa 10.2:

- them `sim/run_questa.ps1` de set `PATH`, `LM_LICENSE_FILE`, va tao ASCII junction khi can
- cap nhat `sim/Makefile` de:
  - auto tao `work` library qua target `prep`
  - danh dau cac target chay la `.PHONY`
  - tranh tinh trang `make coverage` bi bo qua do trung ten voi thu muc `coverage/`

### 4.3. Coverage-oriented programming sequence

`tb/agt/master/seq/apb_program_cov_seq.sv` da duoc nang cap de ho tro:

- ma tran deterministic cho `mode`, `num_chars`, `divider`, `bit_ie`, `ss`
- override rieng tung control bit:
  - `bit_ass_list`
  - `bit_lsb_list`
  - `bit_txneg_list`
  - `bit_rxneg_list`
- tach `cfg_max_loop` ra khoi `loop_count` de co the chay sweep lon ma van ton trong constraint `max_loop inside [1:16]`

Y nghia:

- closure control/programming coverage khong can ep full serial transfer cho moi combination
- stimulus de doan, lap lai duoc, va de maintain hon random closure

### 4.4. New targeted closure test

Da them testcase moi:

- `spi_ctrl_cov_closure_test`
- `spi_cfg_cov_closure_test`

Muc tieu cua test nay:

- sweep day du `num_chars = 1..128`
- sweep ca `bit_ie = 0` va `bit_ie = 1`
- phu toan bo 32 combinations cua `ass/ie/lsb/txneg/rxneg`
- giu bai toan o muc APB programming, khong bien no thanh data-path exhaustive test

## 5. Regression suite hien tai

Regression bucket hien tai gom 9 test:

- `spi_demo_test`
  - smoke test cho baseline flow
- `spi_mode_sweep_test`
  - giu baseline mode regression bucket on dinh
- `spi_boundary_test`
  - boundary `num_chars = 1, 32, 33, 64, 65, 96, 97, 128`
- `spi_irq_disable_test`
  - verify `bit_ie = 0` thi khong assert IRQ
- `spi_divider_sweep_test`
  - divider sweep co data-path activity
- `spi_stress_test`
  - back-to-back traffic voi mix `num_chars` va `divider`
- `spi_program_cov_test`
  - programming coverage test co kich thuoc vua phai
- `spi_ctrl_cov_closure_test`
  - targeted closure test cho `ctrl_prog_cov_grp`
- `spi_cfg_cov_closure_test`
  - targeted closure test cho `cfg_cov_grp`

Danh sach regression trong script da duoc cap nhat tai:

- `sim/run_questa.ps1`

## 6. Verified coverage status

Coverage da duoc rerun va merge lai sau khi them `spi_ctrl_cov_closure_test`.
Artifacts moi nhat:

- `sim/coverage/regression/spi_demo_test.ucdb`
- `sim/coverage/regression/spi_mode_sweep_test.ucdb`
- `sim/coverage/regression/spi_boundary_test.ucdb`
- `sim/coverage/regression/spi_irq_disable_test.ucdb`
- `sim/coverage/regression/spi_divider_sweep_test.ucdb`
- `sim/coverage/regression/spi_stress_test.ucdb`
- `sim/coverage/regression/spi_program_cov_test.ucdb`
- `sim/coverage/regression/spi_ctrl_cov_closure_test.ucdb`
- `sim/coverage/regression/spi_cfg_cov_closure_test.ucdb`
- `sim/coverage/regression/spi_regression_merged.ucdb`
- `sim/coverage/regression/spi_regression_coverage.txt`

### 6.1. Control programming closure

Muc tieu user dat ra la day `TYPE ctrl program cov group` len tren `90%`.
Ket qua sau cap nhat:

- `TYPE /spi_cov_pkg/spi_cov/ctrl_prog_cov_grp`: `100.0%`
- `ctrl_char_len_cov`: `100.0%`
- `ctrl_cross`: `100.0%`
- `ctrl_len_x_ie`: `100.0%`

Day la ket qua da verify tu report merged:

- `sim/coverage/regression/spi_regression_coverage.txt`

### 6.2. Cac functional coverage diem sang

- `cfg_cov_grp`: `93.7%`
- `cfg_cov_grp::num_chars_cov`: `100.0%`
- `cfg_cov_grp::divider_cov`: `100.0%`
- `cfg_cov_grp::ctrl_cross`: `100.0%`
- `cfg_cov_grp::irq_x_num_dwords`: `100.0%`
- `cfg_cov_grp::divider_x_num_dwords`: `100.0%`
- `divider_prog_cov_grp::divider_cov`: `100.0%`
- total covergroup coverage: `98.7%`

### 6.3. Remaining functional gaps

Sau dot closure nay, cac gap con lai tap trung o cross ma tran lon hon:

- `cfg_cov_grp::mode_x_num_chars`: `81.2%`
- `cfg_cov_grp::mode_x_divider`: `62.5%`
- `cfg_cov_grp::maxloop_cov`: `62.5%`

Danh gia chuyen nghiep:

- day khong con la gap "control programming"
- day la gap cua config-space cross lon hon, can test data-path/mode strategy ro hon neu muon day tiep

### 6.4. Code coverage snapshot

Code coverage tong theo filtered file view hien tai:

- total code coverage by file: `62.2%`

Mot vai diem chinh:

- `dut/spi_clgen.v` branch coverage: `100.0%`
- `dut/spi_top.v` branch coverage: `100.0%`
- `dut/spi_shift.v` branch coverage: `74.6%`

Ket luan:

- control/programming functional closure da dat muc mong muon
- code coverage van con la bai toan khac, can them mode-specific data-path testing neu muon day tiep

## 7. Commands

### 7.1. Git Bash flow

```bash
cd /d/DV_Project/lab_spi_tb/sim
export PATH="/d/questasim/win64:$PATH"
export LM_LICENSE_FILE="D:/questasim/win64/LICENSE.dat"
export SPI_TB_DIR="D:/DV_Project/lab_spi_tb"
```

Compile:

```bash
make -B -f Makefile coverage_compile=1 compile_spi QUESTA_ROOT=D:/questasim
```

Run full regression:

```bash
make -f Makefile regression QUESTA_ROOT=D:/questasim
```

Run full regression with merged coverage:

```bash
make -f Makefile regression_cov QUESTA_ROOT=D:/questasim
```

Run 1 test:

```bash
make -B -f Makefile vopt_run test_name=spi_demo_test QUESTA_ROOT=D:/questasim
```

Run 1 coverage test:

```bash
make -B -f Makefile coverage_run test_name=spi_ctrl_cov_closure_test QUESTA_ROOT=D:/questasim
```

View merged coverage:

```bash
vsim -viewcov coverage/regression/spi_regression_merged.ucdb
```

Dump text report:

```bash
vcover report -details coverage/regression/spi_regression_merged.ucdb
```

### 7.2. PowerShell wrapper flow

Compile:

```powershell
powershell -ExecutionPolicy Bypass -File .\sim\run_questa.ps1 -Target compile_spi
```

Run full regression:

```powershell
powershell -ExecutionPolicy Bypass -File .\sim\run_questa.ps1 -Target regression
```

Run merged regression coverage:

```powershell
powershell -ExecutionPolicy Bypass -File .\sim\run_questa.ps1 -Target regression_cov
```

## 8. Important next tests

Neu muon tiep tuc theo huong cong nghiep, 4 testcase nen uu tien tiep theo la:

1. `spi_tip_busy_write_protect_test`
   - verify `CTRL`, `DIVIDER`, `SS` khong bi update khi `tip` dang active
   - rat quan trong vi RTL co explicit guard `&& !tip`

2. `spi_reset_mid_transfer_test`
   - assert reset giua transaction
   - check state cleanup, `go` clear, `ss_pad_o`, IRQ, va scoreboard behavior

3. `spi_ss_behavior_test`
   - verify `ass=0/1`
   - check active-low slave select behavior va deassert timing quanh transaction

4. `spi_mode23_data_path_test`
   - day that su data-path closure cho mode 1/2/3
   - muc tieu la dong `mode_x_num_chars` va mot phan `mode_x_divider` bang test co checker hop le

## 9. Key technical learnings

Nhung bai hoc ky thuat quan trong nhat rut ra tu dot nay:

### 9.1. Coverage closure khong nen dua vao random may man

Voi coverage matrix ro rang nhu `char_len x bit_ie` hoac control-bit cross, deterministic sweep cho:

- closure nhanh hon
- de debug hon
- de reproduce hon
- de maintain hon

### 9.2. Nen tach data-path validation va programming-space closure

Khong nen ep moi combination CSR deu chay full serial traffic.
Cach tach bucket giup:

- regression nhanh hon
- checker don gian hon
- muc tieu cua moi test ro hon

### 9.3. Boundary values quan trong hon sample deu

Voi SPI controller co packing 32-bit, cac moc sau rat gia tri:

- `1`
- `32`, `33`
- `64`, `65`
- `96`, `97`
- `128`

Day la noi de lo bug ve:

- packing/unpacking
- mask generation
- word count calculation
- scoreboard alignment

### 9.4. Config object, DUT programming, va checker expectation phai di cung nhau

Neu testcase doi config trong `spi_cfg` ma khong write that vao DUT, coverage se dep nhung verify se "ao".
Flow dung phai la:

- testcase dat expectation
- APB write that vao DUT
- predictor/checker doc expectation do

### 9.5. Tooling reliability cung la mot phan cua verification

Trong moi truong EDA cu, nhung van de sau rat de lam mat thoi gian:

- path co dau/khoang trang
- target make trung ten voi thu muc
- thieu `work` library trong clean build

Fix duoc nhung diem nay giup regression tin cay hon khong kem viec them testcase.

## 10. Conclusion

Trang thai project hien tai da dat muc tot cho mot mini SPI DV project:

- co regression co cau truc
- co flow chay duoc tren Questa 10.2/Git Bash
- co coverage-driven programming suite
- da closure `ctrl_prog_cov_grp` tu muc thieu bins len `100.0%`
- da day `cfg_cov_grp` len tren nguong muc tieu `90%`
- da xac dinh ro phan future work tiep theo theo uu tien ky thuat

Neu tiep tuc phat trien, buoc hop ly nhat la day `tip` protection, reset-mid-transfer, va full mode data-path closure.
