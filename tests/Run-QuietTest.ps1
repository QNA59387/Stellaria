param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_]+\.gd$')]
    [string]$TestScript,
    [ValidateRange(5, 600)]
    [int]$TimeoutSeconds = 60
)

# Windowless and silent. Never uses editor Play/Stop or touches normal audio settings.
$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
$enginePath = Join-Path (Split-Path -Parent $projectDir) '.tools/godot-4.6.3/Godot_v4.6.3-stable_win64.exe'
$testPath = Join-Path $PSScriptRoot $TestScript
if (-not (Test-Path -LiteralPath $enginePath -PathType Leaf)) { throw "Godot not found: $enginePath" }
if (-not (Test-Path -LiteralPath $testPath -PathType Leaf)) { throw "Test not found: $testPath" }
$logDir = Join-Path $projectDir 'validation'
[void][System.IO.Directory]::CreateDirectory($logDir)
$runId = [Guid]::NewGuid().ToString('N')
$logPath = Join-Path $logDir ("quiet-{0}-{1}.log" -f [IO.Path]::GetFileNameWithoutExtension($TestScript), $runId)
$startInfo = New-Object System.Diagnostics.ProcessStartInfo
$startInfo.FileName = $enginePath
$startInfo.WorkingDirectory = $projectDir
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $true
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
$startInfo.Arguments = '--headless --audio-driver Dummy --path "{0}" --log-file "{1}" --script "res://tests/{2}"' -f $projectDir, $logPath, $TestScript
$testProcess = New-Object System.Diagnostics.Process
$testProcess.StartInfo = $startInfo
try {
    [void]$testProcess.Start()
    # Read both pipes asynchronously, preventing a full error pipe from blocking exit.
    $stdoutTask = $testProcess.StandardOutput.ReadToEndAsync()
    $stderrTask = $testProcess.StandardError.ReadToEndAsync()
    if (-not $testProcess.WaitForExit($TimeoutSeconds * 1000)) {
        $testProcess.Kill() # Only the process this script started; never the editor.
        $testProcess.WaitForExit()
        throw "Quiet test timed out. Log: $logPath"
    }
    $stdoutText = $stdoutTask.GetAwaiter().GetResult()
    $stderrText = $stderrTask.GetAwaiter().GetResult()
    if ($stdoutText) { Write-Output $stdoutText.TrimEnd() }
    if ($stderrText) { Write-Output $stderrText.TrimEnd() }
    $testExitCode = $testProcess.ExitCode
    if ($stdoutText -match 'SCRIPT ERROR:' -or $stderrText -match 'SCRIPT ERROR:') { $testExitCode = 1 }
    Write-Output ("QUIET_TEST exit={0} log={1}" -f $testExitCode, $logPath)
}
finally {
    $testProcess.Dispose()
}
exit $testExitCode
