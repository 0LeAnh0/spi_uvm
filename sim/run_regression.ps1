param(
  [string]$QuestaRoot = "D:\questasim",
  [string]$UvmDpiLib = "",
  [string]$VoptTop = "vopt_top",
  [string]$Mode = "run",
  [string]$CoverageDir = "coverage\regression",
  [string[]]$Tests = @(
    "spi_demo_test",
    "spi_mode_sweep_test",
    "spi_boundary_test",
    "spi_irq_disable_test",
    "spi_divider_sweep_test",
    "spi_stress_test",
    "spi_program_cov_test",
    "spi_ctrl_cov_closure_test",
    "spi_cfg_cov_closure_test"
  )
)

$ErrorActionPreference = "Stop"

$QuestaRoot = $QuestaRoot.Trim('"')
$UvmDpiLib = $UvmDpiLib.Trim('"')
$VoptTop = $VoptTop.Trim('"')
$Mode = $Mode.Trim('"')
$CoverageDir = $CoverageDir.Trim('"')

if ([string]::IsNullOrWhiteSpace($UvmDpiLib)) {
  $UvmDpiLib = Join-Path $QuestaRoot "uvm-1.1d\win64\uvm_dpi"
}

$vsimExe = Join-Path $QuestaRoot "win64\vsim.exe"
$vcoverExe = Join-Path $QuestaRoot "win64\vcover.exe"

if (-not (Test-Path $vsimExe)) {
  throw "vsim executable not found: $vsimExe"
}

if ($Mode -eq "coverage" -and -not (Test-Path $vcoverExe)) {
  throw "vcover executable not found: $vcoverExe"
}

if ($Mode -eq "coverage") {
  New-Item -ItemType Directory -Force -Path $CoverageDir | Out-Null
  Get-ChildItem -Path $CoverageDir -Filter "*.ucdb" -ErrorAction SilentlyContinue | Remove-Item -Force
  Remove-Item -Path (Join-Path $CoverageDir "spi_regression_merged.ucdb") -ErrorAction SilentlyContinue
  Remove-Item -Path (Join-Path $CoverageDir "spi_regression_coverage.txt") -ErrorAction SilentlyContinue
}

$fail = 0

foreach ($test in $Tests) {
  Write-Host ""
  if ($Mode -eq "coverage") {
    Write-Host ("===== Running coverage for {0} =====" -f $test)
    $env:UVCOV_FILE = ("{0}/{1}.ucdb" -f ($CoverageDir -replace '\\','/'), $test)
    & $vsimExe -sv_lib $UvmDpiLib -c -sv_seed random -coverage $VoptTop -do cov.do ("+UVM_TESTNAME={0}" -f $test)
  } else {
    Write-Host ("===== Running {0} =====" -f $test)
    & $vsimExe -sv_lib $UvmDpiLib -c $VoptTop -do sim.do ("+UVM_TESTNAME={0}" -f $test)
  }

  if ($LASTEXITCODE -ne 0) {
    $fail = 1
  }
}

Remove-Item Env:UVCOV_FILE -ErrorAction SilentlyContinue

if ($fail -ne 0) {
  exit $fail
}

if ($Mode -eq "coverage") {
  $mergedUcdb = Join-Path $CoverageDir "spi_regression_merged.ucdb"
  $coverageReport = Join-Path $CoverageDir "spi_regression_coverage.txt"
  $ucdbFiles = Get-ChildItem -Path $CoverageDir -Filter "*.ucdb" | ForEach-Object { $_.FullName }

  & $vcoverExe merge $mergedUcdb $ucdbFiles
  if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
  }

  (& $vcoverExe report -details $mergedUcdb) | Out-File -FilePath $coverageReport -Encoding ascii
}
