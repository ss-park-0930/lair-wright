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
    $logName = ($Label -replace '[^A-Za-z0-9]', '_').ToLowerInvariant()
    $logPath = Join-Path $projectRoot ".godot/$logName.log"
    $effectiveArguments = @("--log-file", $logPath) + $Arguments
    $output = & $godotPath @effectiveArguments 2>&1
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
Invoke-GodotCheck -Label "Internationalization" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/i18n_test.gd"
)
Invoke-GodotCheck -Label "Domain foundation" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/balance/domain_foundation_test.gd"
)
Invoke-GodotCheck -Label "Battle unit state" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/battle_unit_state_test.gd"
)
Invoke-GodotCheck -Label "Battle squad simulation" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/battle_simulation_squad_test.gd"
)
Invoke-GodotCheck -Label "Battle attack range precision" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/battle_simulation_attack_range_precision_test.gd"
)
Invoke-GodotCheck -Label "Monster squad battle scene" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/monster_squad_battle_scene_test.gd"
)
Invoke-GodotCheck -Label "Monster squad spider attack visibility" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/monster_squad_spider_attack_audit_test.gd"
)
Invoke-GodotCheck -Label "Thornback crawler v2 sprite sheet" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/thornback_crawler_v2_sheet_test.gd"
)
Invoke-GodotCheck -Label "Dungeon map" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/dungeon/dungeon_map_test.gd"
)
Invoke-GodotCheck -Label "Map editor" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/dungeon/map_editor_test.gd"
)
Invoke-GodotCheck -Label "Enemy route assignment" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/enemy_route_assignment_test.gd"
)
Invoke-GodotCheck -Label "Thornback crawler map test" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/battle/thornback_crawler_map_test.gd"
)
Invoke-GodotCheck -Label "Prototype smoke" -Arguments @(
    "--headless", "--path", $projectRoot,
    "--script", "res://tests/smoke_test.gd"
)

Write-Host "ALL_CHECKS_OK"
