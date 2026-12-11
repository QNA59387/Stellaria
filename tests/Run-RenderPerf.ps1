param(
    [ValidateRange(10, 600)][int]$TimeoutSeconds = 120,
    [ValidatePattern('^[A-Za-z0-9_]+\.gd$')][string]$TestScript = 'perf_cpu_matrix.gd'
)
# Explicit user permission required: this opens a real render window, with Dummy audio.
$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
$enginePath = Join-Path (Split-Path -Parent $projectDir) '.tools/godot-4.6.3/Godot_v4.6.3-stable_win64.exe'
$logPath = Join-Path $projectDir ('validation/render-perf-' + [Guid]::NewGuid().ToString('N') + '.log')
$info = New-Object System.Diagnostics.ProcessStartInfo
$info.FileName = $enginePath
$info.WorkingDirectory = $projectDir
$info.UseShellExecute = $false
$info.CreateNoWindow = $true
$info.RedirectStandardOutput = $true
$info.RedirectStandardError = $true
$info.Arguments = '--audio-driver Dummy --disable-vsync --fixed-fps 60 --windowed --resolution 1280x720 --path "{0}" --log-file "{1}" --script "res://tests/{2}"' -f $projectDir, $logPath, $TestScript
$testProcess = New-Object System.Diagnostics.Process
$testProcess.StartInfo = $info
try {
    [void]$testProcess.Start()
    $stdoutTask = $testProcess.StandardOutput.ReadToEndAsync()
    $stderrTask = $testProcess.StandardError.ReadToEndAsync()
    if (-not $testProcess.WaitForExit($TimeoutSeconds * 1000)) {
        $testProcess.Kill()
        $testProcess.WaitForExit()
        throw "Render performance test timed out. Log: $logPath"
    }
    $stdoutText = $stdoutTask.GetAwaiter().GetResult()
    $stderrText = $stderrTask.GetAwaiter().GetResult()
    Write-Output $stdoutText
    Write-Output $stderrText
    $resultCode = $testProcess.ExitCode
    if ($stdoutText -match 'SCRIPT ERROR:' -or $stderrText -match 'SCRIPT ERROR:') { $resultCode = 1 }
    Write-Output "RENDER_PERF exit=$resultCode log=$logPath"
} finally { $testProcess.Dispose() }
exit $resultCode
