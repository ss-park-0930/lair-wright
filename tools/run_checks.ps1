param(
    [string]$GodotExecutable = ".tools/godot-4.7.1/Godot_v4.7.1-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$godotPath = Join-Path $projectRoot $GodotExecutable

if (-not (Test-Path -LiteralPath $godotPath -PathType Leaf)) {
    throw "Godot executable was not found: $godotPath"
}

function Invoke-GodotCheck {
    param(
        [string]$Label,
        [string[]]$Arguments
    )

    Write-Host "[$Label]"
    $output = & $godotPath @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $output | ForEach-Object { Write-Host $_ }
    $hasScriptError = $output | Select-String -Pattern "SCRIPT ERROR|Parse Error|Compile Error"
    if ($exitCode -ne 0 -or $hasScriptError) {
        throw "$Label failed with exit code $exitCode"
    }
}

Invoke-GodotCheck -Label "Editor scan" -Arguments @(
    "--headless", "--editor", "--path", $projectRoot, "--quit"
)
Invoke-GodotCheck -Label "Domain foundation" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/balance/domain_foundation_test.gd"
)
Invoke-GodotCheck -Label "Prototype smoke" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/smoke_test.gd"
)

Write-Host "ALL_CHECKS_OK"
