# Build and run all unit tests (FPCUnit).
# Usage: pwsh -NoProfile -File tests/run_tests.ps1
$ErrorActionPreference = 'Stop'
$Fpc = 'C:\fpcupdeluxe\fpc\bin\x86_64-win64\fpc.exe'
if (-not (Test-Path $Fpc)) { throw "fpc not found: $Fpc" }
$Root = Split-Path -Parent $PSScriptRoot
Push-Location $Root
try {
    $Failed = 0
    foreach ($Test in @('dfmtext_tests', 'convert_tests')) {
        & $Fpc -Mobjfpc -Sh -Fu. `
            '-FuC:\fpcupdeluxe\fpc\units\x86_64-win64\fcl-fpcunit' `
            '-FEtests' "-otests\$Test.exe" "tests\$Test.lpr"
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        & "tests\$Test.exe" --all '--format=plain'
        if ($LASTEXITCODE -ne 0) { $Failed = 1 }
    }
    exit $Failed
} finally {
    Pop-Location
}
