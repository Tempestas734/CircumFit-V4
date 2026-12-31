$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$python = Join-Path $repoRoot ".venv-collector\Scripts\python.exe"
$venv = Join-Path $repoRoot ".venv-collector"

Push-Location $repoRoot
try {
    if (-not (Test-Path $python)) {
        & py -3.11 -m venv $venv
        if ($LASTEXITCODE -ne 0) {
            throw "Python 3.11 is required. Install it, then run this script again."
        }
    }

    & $python -m pip install --upgrade pip
    if ($LASTEXITCODE -ne 0) { throw "Could not update pip." }

    & $python -m pip install -r measure\requirements.txt pyinstaller==6.15.0
    if ($LASTEXITCODE -ne 0) { throw "Could not install the collector build dependencies." }

    & $python -m PyInstaller `
        --noconfirm `
        --clean `
        --onefile `
        --windowed `
        --name CircumFitCollector `
        --collect-all mediapipe `
        --collect-all cv2 `
        --add-data "measure\static;measure\static" `
        measure\windows_launcher.py
    if ($LASTEXITCODE -ne 0) { throw "Could not build the Windows application." }

    Write-Host ""
    Write-Host "Build complete: $repoRoot\dist\CircumFitCollector.exe"
}
finally {
    Pop-Location
}
