<#
Runs Godot (or any program) on a separate, never-shown Windows desktop, so a capture or a windowed test makes no window, no
taskbar button and no focus change on the user's screen -- not even for a moment (2026-12-11 user: "잠깐 생기는 것도 안보이게").
The program's output goes to -LogFile (Godot: pass --log-file yourself or rely on print to the log below).

Example:
  powershell -NoProfile -ExecutionPolicy Bypass -File tests/Run-Hidden.ps1 -Program "..\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe" `
    -Arguments '--audio-driver Dummy --path . -s res://tests/some_capture.gd' -LogFile validation/hidden.log -TimeoutSeconds 180
Exit code: the program's exit code, or 124 on timeout (the program is then ended; only the process this script started).
#>
param(
	[Parameter(Mandatory = $true)][string]$Program,
	[string]$Arguments = "",
	[string]$LogFile = "",
	[int]$TimeoutSeconds = 180,
	[string]$WorkingDirectory = (Get-Location).Path
)

$source = @"
using System;
using System.Runtime.InteropServices;
public static class StellariaHiddenDesktop {
	[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr devmode, int flags, uint access, IntPtr attributes);
	[DllImport("user32.dll", SetLastError = true)] static extern bool CloseDesktop(IntPtr desktop);
	[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
	struct STARTUPINFO {
		public int cb; public string lpReserved; public string lpDesktop; public string lpTitle;
		public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
		public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError;
	}
	[StructLayout(LayoutKind.Sequential)]
	struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
	[DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern bool CreateProcessW(string app, System.Text.StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags,
		IntPtr env, string cwd, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
	[DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint ms);
	[DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr handle, out uint code);
	[DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr handle, uint code);
	[DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);

	public static int Run(string commandLine, string workingDirectory, int timeoutMs) {
		string name = "StellariaHidden" + System.Diagnostics.Process.GetCurrentProcess().Id;
		IntPtr desktop = CreateDesktopW(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000u, IntPtr.Zero); // GENERIC_ALL
		if (desktop == IntPtr.Zero) return -2;
		try {
			STARTUPINFO si = new STARTUPINFO();
			si.cb = Marshal.SizeOf(typeof(STARTUPINFO));
			si.lpDesktop = name;
			PROCESS_INFORMATION pi;
			var cmd = new System.Text.StringBuilder(commandLine);
			if (!CreateProcessW(null, cmd, IntPtr.Zero, IntPtr.Zero, false, 0x08000000u, IntPtr.Zero, workingDirectory, ref si, out pi)) return -3;
			try {
				uint waited = WaitForSingleObject(pi.hProcess, (uint)timeoutMs);
				if (waited != 0) { TerminateProcess(pi.hProcess, 124); WaitForSingleObject(pi.hProcess, 5000); return 124; }
				uint code; GetExitCodeProcess(pi.hProcess, out code);
				return (int)code;
			} finally { CloseHandle(pi.hThread); CloseHandle(pi.hProcess); }
		} finally { CloseDesktop(desktop); }
	}
}
"@
if (-not ("StellariaHiddenDesktop" -as [type])) { Add-Type -TypeDefinition $source -Language CSharp }

$programPath = (Resolve-Path $Program).Path
$line = '"' + $programPath + '" ' + $Arguments
if ($LogFile -ne "") {
	$logPath = [System.IO.Path]::GetFullPath((Join-Path $WorkingDirectory $LogFile))
	if (Test-Path $logPath) { Remove-Item $logPath -Force }
	if ($programPath -match "Godot") {
		# Engine options must come before " -- " (everything after it goes to the script as user arguments).
		$logOption = ' --log-file "' + $logPath + '"'
		$split = $line.IndexOf(' -- ')
		if ($split -ge 0) { $line = $line.Substring(0, $split) + $logOption + $line.Substring($split) } else { $line += $logOption }
	}
}
$code = [StellariaHiddenDesktop]::Run($line, $WorkingDirectory, $TimeoutSeconds * 1000)
exit $code
