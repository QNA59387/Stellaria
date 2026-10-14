param([string]$Prefix = 'meteor-refinement', [switch]$SampleOnly)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$enginePath = Join-Path $projectRoot '../.tools/godot-4.6.3/Godot_v4.6.3-stable_win64.exe'
if ($Prefix -notmatch '^[a-zA-Z0-9_-]+$') { throw 'Invalid capture prefix' }
$captureLog = Join-Path $projectRoot "validation/$Prefix.log"
$arguments = '--path "{0}" --audio-driver Dummy --disable-vsync --log-file "{1}" -s tests/theme_prototype_capture.gd -- {2}' -f $projectRoot, $captureLog, $Prefix
if ($SampleOnly) { $arguments += ' sample' }
$captureProcess = Start-Process -FilePath $enginePath -ArgumentList $arguments -WorkingDirectory $projectRoot -WindowStyle Hidden -PassThru
if (-not $captureProcess.WaitForExit(45000)) {
    $captureProcess.Kill()
    throw 'Owned capture process timed out'
}
$logText = Get-Content -LiteralPath $captureLog -Raw
Write-Output $logText
if ($captureProcess.ExitCode -ne 0 -or $logText -match 'SCRIPT ERROR:|SHADER ERROR:|Parse Error|Shader compilation failed') { exit 1 }
if ($logText -notmatch 'CAPTURED') { throw 'No image captured' }
