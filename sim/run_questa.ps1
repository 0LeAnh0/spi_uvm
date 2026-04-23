param(
  [string]$Target = "vopt_run",
  [string]$TestName = "spi_demo_test",
  [string]$QuestaRoot = "D:\questasim",
  [string]$MakeExe = "",
  [string]$WorkspaceRoot = "",
  [string]$AsciiRoot = "",
  [string]$CoverageDir = "",
  [string[]]$RegressionTests = @(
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

if ([string]::IsNullOrWhiteSpace($WorkspaceRoot)) {
  $WorkspaceRoot = Split-Path -Parent $PSScriptRoot
}

if ([string]::IsNullOrWhiteSpace($AsciiRoot)) {
  $AsciiRoot = Join-Path $env:TEMP "lab_spi_tb_ascii"
}

if ([string]::IsNullOrWhiteSpace($CoverageDir)) {
  $CoverageDir = Join-Path $AsciiRoot "sim\coverage\regression"
}

$QuestaRoot = $QuestaRoot.Trim('"')
$MakeExe = $MakeExe.Trim('"')

if ([string]::IsNullOrWhiteSpace($MakeExe)) {
  $makeCandidates = @(
    "C:\WINDOWS\system32\make.exe",
    "C:\Program Files\Git\usr\bin\make.exe",
    "C:\Program Files\Git\mingw64\bin\make.exe"
  )
  $resolvedMake = Get-Command make.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
  if (-not [string]::IsNullOrWhiteSpace($resolvedMake)) {
    $MakeExe = $resolvedMake
  } else {
    foreach ($candidate in $makeCandidates) {
      if (Test-Path $candidate) {
        $MakeExe = $candidate
        break
      }
    }
  }
}

if ([string]::IsNullOrWhiteSpace($MakeExe)) {
  throw "make executable not found. Provide -MakeExe or add make.exe to PATH."
}

$questaBin = Join-Path $QuestaRoot "win64"
$licenseFile = Join-Path $questaBin "LICENSE.dat"

if (-not (Test-Path $questaBin)) {
  throw "Questa bin directory not found: $questaBin"
}
if (-not (Test-Path $licenseFile)) {
  throw "License file not found: $licenseFile"
}

if (Test-Path $AsciiRoot) {
  $existing = Get-Item $AsciiRoot
  if (-not $existing.Attributes.ToString().Contains("ReparsePoint")) {
    throw "ASCII path already exists and is not a junction: $AsciiRoot"
  }
  if (-not (Test-Path (Join-Path $AsciiRoot "sim"))) {
    Remove-Item -Path $AsciiRoot -Force
    New-Item -ItemType Junction -Path $AsciiRoot -Target $WorkspaceRoot | Out-Null
  }
} else {
  New-Item -ItemType Junction -Path $AsciiRoot -Target $WorkspaceRoot | Out-Null
}

$env:PATH = "$questaBin;$env:PATH"
$env:LM_LICENSE_FILE = $licenseFile
$env:SPI_TB_DIR = $AsciiRoot

function Invoke-MakeTarget {
  param(
    [Parameter(Mandatory = $true)]
    [string]$MakeTarget,
    [string]$ActiveTestName = "",
    [string[]]$ExtraVars = @()
  )

  $args = @("-f", "Makefile", $MakeTarget, "QUESTA_ROOT=$($QuestaRoot -replace '\\','/')")
  if (-not [string]::IsNullOrWhiteSpace($ActiveTestName)) {
    $args += "test_name=$ActiveTestName"
  }
  if ($ExtraVars.Count -gt 0) {
    $args += $ExtraVars
  }

  $makeProc = Start-Process -FilePath $MakeExe -ArgumentList $args -NoNewWindow -Wait -PassThru
  return $makeProc.ExitCode
}

Push-Location (Join-Path $AsciiRoot "sim")
try {
  if ($Target -eq "compile_spi") {
    $exitCode = Invoke-MakeTarget -MakeTarget "compile_spi"
  } elseif ($Target -eq "coverage") {
    $exitCode = Invoke-MakeTarget -MakeTarget "coverage" -ActiveTestName $TestName
  } elseif ($Target -eq "regression") {
    $results = @()
    $exitCode = Invoke-MakeTarget -MakeTarget "compile_spi"
    if ($exitCode -ne 0) {
      exit $exitCode
    }

    foreach ($regressionTest in $RegressionTests) {
      Write-Host ""
      Write-Host ("===== Running {0} =====" -f $regressionTest)
      $testExitCode = Invoke-MakeTarget -MakeTarget "vopt_run" -ActiveTestName $regressionTest
      $results += [pscustomobject]@{
        TestName = $regressionTest
        ExitCode = $testExitCode
        Status   = $(if ($testExitCode -eq 0) { "PASS" } else { "FAIL" })
      }
      if ($testExitCode -ne 0) {
        $exitCode = $testExitCode
      }
    }

    Write-Host ""
    Write-Host "===== Regression Summary ====="
    foreach ($result in $results) {
      Write-Host ("{0,-24} {1}" -f $result.TestName, $result.Status)
    }

    $failedTests = $results | Where-Object { $_.ExitCode -ne 0 }
    if ($failedTests.Count -gt 0) {
      Write-Host ""
      Write-Host ("Regression failed: {0} test(s) failed." -f $failedTests.Count)
      $exitCode = 1
    } else {
      Write-Host ""
      Write-Host ("Regression passed: {0} test(s)." -f $results.Count)
      $exitCode = 0
    }
  } elseif ($Target -eq "regression_cov") {
    $results = @()
    $vcoverExe = Join-Path $questaBin "vcover.exe"
    $coverageDirReal = $CoverageDir
    $mergedUcdb = Join-Path $coverageDirReal "spi_regression_merged.ucdb"
    $coverageReport = Join-Path $coverageDirReal "spi_regression_coverage.txt"
    $coverageSummary = Join-Path $coverageDirReal "spi_regression_summary.txt"

    if (-not (Test-Path $vcoverExe)) {
      throw "vcover executable not found: $vcoverExe"
    }

    New-Item -ItemType Directory -Path $coverageDirReal -Force | Out-Null
    Get-ChildItem -Path $coverageDirReal -Filter "*.ucdb" -ErrorAction SilentlyContinue | Remove-Item -Force
    if (Test-Path $coverageReport) {
      Remove-Item -Path $coverageReport -Force
    }
    if (Test-Path $coverageSummary) {
      Remove-Item -Path $coverageSummary -Force
    }

    $exitCode = Invoke-MakeTarget -MakeTarget "compile_spi" -ExtraVars @("coverage_compile=1")
    if ($exitCode -ne 0) {
      exit $exitCode
    }

    foreach ($regressionTest in $RegressionTests) {
      $testUcdb = Join-Path $coverageDirReal "$regressionTest.ucdb"
      $env:UVCOV_FILE = ($testUcdb -replace '\\','/')

      Write-Host ""
      Write-Host ("===== Running coverage for {0} =====" -f $regressionTest)
      $testExitCode = Invoke-MakeTarget -MakeTarget "coverage_run" -ActiveTestName $regressionTest
      $results += [pscustomobject]@{
        TestName = $regressionTest
        ExitCode = $testExitCode
        Status   = $(if ($testExitCode -eq 0) { "PASS" } else { "FAIL" })
        UcdbFile = $testUcdb
      }
      if ($testExitCode -ne 0) {
        $exitCode = $testExitCode
      }
    }

    Remove-Item Env:UVCOV_FILE -ErrorAction SilentlyContinue

    $generatedUcdbs = $results | Where-Object { (Test-Path $_.UcdbFile) }
    if ($generatedUcdbs.Count -gt 0) {
      & $vcoverExe merge $mergedUcdb ($generatedUcdbs | ForEach-Object { $_.UcdbFile })
      if ($LASTEXITCODE -ne 0) {
        $exitCode = 1
      } else {
        (& $vcoverExe report -details $mergedUcdb) | Out-File -FilePath $coverageReport -Encoding ascii
      }
    }

    Write-Host ""
    Write-Host "===== Regression Coverage Summary ====="
    foreach ($result in $results) {
      Write-Host ("{0,-24} {1}" -f $result.TestName, $result.Status)
    }
    if (Test-Path $mergedUcdb) {
      Write-Host ("Merged UCDB : {0}" -f $mergedUcdb)
    }
    if (Test-Path $coverageReport) {
      Write-Host ("Coverage rpt : {0}" -f $coverageReport)
    }

    $failedTests = $results | Where-Object { $_.ExitCode -ne 0 }
    if ($failedTests.Count -gt 0) {
      Write-Host ""
      Write-Host ("Regression coverage run completed with {0} failed test(s)." -f $failedTests.Count)
      $exitCode = 1
    } else {
      Write-Host ""
      Write-Host ("Regression coverage run passed: {0} test(s)." -f $results.Count)
      if ($exitCode -eq 0) {
        $exitCode = 0
      }
    }

    $summaryLines = @("Regression coverage summary")
    $summaryLines += $results | ForEach-Object { "{0,-24} {1}" -f $_.TestName, $_.Status }
    if (Test-Path $mergedUcdb) {
      $summaryLines += "Merged UCDB : $mergedUcdb"
    }
    if (Test-Path $coverageReport) {
      $summaryLines += "Coverage rpt : $coverageReport"
    }
    $summaryLines += "Exit code    : $exitCode"
    $summaryLines | Out-File -FilePath $coverageSummary -Encoding ascii
  } else {
    $exitCode = Invoke-MakeTarget -MakeTarget "compile_spi"
    if ($exitCode -ne 0) {
      exit $exitCode
    }
    $exitCode = Invoke-MakeTarget -MakeTarget $Target -ActiveTestName $TestName
  }
  exit $exitCode
} finally {
  Pop-Location
}
