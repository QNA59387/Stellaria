param([switch]$Editor)
$ErrorActionPreference = 'Stop'
$engine = Join-Path (Split-Path $PSScriptRoot -Parent) '.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe'
if (!(Test-Path -LiteralPath $engine)) {
    throw 'Godot 4.6.3 실행기를 찾을 수 없습니다. Godot에서 project.godot을 직접 가져오세요.'
}

# Keep each editor/game process away from the shared user://logs file.
# This prevents a headless regression run from racing the interactive editor.
$log = Join-Path $env:TEMP ("stellaria-godot-{0}.log" -f $PID)
if ($Editor) { & $engine --path $PSScriptRoot --editor --log-file $log }
else { & $engine --path $PSScriptRoot --log-file $log }
