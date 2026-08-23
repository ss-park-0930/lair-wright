param(
    [string]$GodotExecutable = ".tools/godot-4.7.1/Godot_v4.7.1-stable_win64.exe"
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$godotPath = Join-Path $projectRoot $GodotExecutable

if (-not (Test-Path -LiteralPath $godotPath -PathType Leaf)) {
    throw "Godot executable was not found: $godotPath"
}

& $godotPath --path $projectRoot "res://devtools/map_editor/map_editor.tscn"
