# dev_reload.ps1 — keeps `flutter run` alive in the background so code changes
# can be hot-reloaded without a terminal.
#
# How it works:
#   * Launches `flutter run -d <device>` with stdin wired to a pipe.
#   * Watches a signal file (`dev_reload_cmd.txt`); when you drop a command
#     into it, the command is forwarded to the running `flutter run` process.
#
# Commands you can drop into the signal file:
#   r   hot reload  (fast, preserves state)
#   R   hot restart (slower, resets app state)
#   q   quit        (stops flutter run + this helper)
#
# Usage:
#   Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','tools\dev_reload.ps1' -WindowStyle Hidden
#   Set-Content dev_reload_cmd.txt 'r'      # trigger a hot reload
#
# Logs flutter output to `flutter_run.log` in the project root.

param(
  [string]$Device = 'emulator-5554',
  [string]$SignalFile = 'dev_reload_cmd.txt',
  [string]$LogFile = 'flutter_run.log'
)

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$signalPath = Join-Path $root $SignalFile
$logPath = Join-Path $root $LogFile

# Remove a stale signal so a previous session cannot reload the new one.
Remove-Item $signalPath -ErrorAction SilentlyContinue

# Resolve the flutter entry point (flutter.bat on Windows).
$flutter = (Get-Command flutter -ErrorAction Stop).Source

$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = 'cmd.exe'
$psi.Arguments = "/c `"$flutter`" run -d $Device"
$psi.WorkingDirectory = $root
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true

$proc = [System.Diagnostics.Process]::new()
$proc.StartInfo = $psi

$logSync = [System.Threading.Mutex]::new()
function Write-Log([string]$line) {
  $logSync.WaitOne() | Out-Null
  try { Add-Content -Path $logPath -Value $line -Encoding UTF8 } catch {}
  finally { $logSync.ReleaseMutex() }
}

$proc.add_OutputDataReceived({
  param($sender, $e)
  if ($null -ne $e.Data) { Write-Log $e.Data }
})
$proc.add_ErrorDataReceived({
  param($sender, $e)
  if ($null -ne $e.Data) { Write-Log "STDERR: $($e.Data)" }
})

Write-Log '--- dev_reload: starting flutter run ---'
$proc.Start() | Out-Null
$proc.BeginOutputReadLine()
$proc.BeginErrorReadLine()

while (-not $proc.HasExited) {
  if (Test-Path $signalPath) {
    $cmd = (Get-Content $signalPath -Raw -ErrorAction SilentlyContinue).Trim()
    Remove-Item $signalPath -Force -ErrorAction SilentlyContinue
    if ($cmd) {
      Write-Log "--- dev_reload: forwarding command '$cmd' ---"
      $proc.StandardInput.WriteLine($cmd)
      $proc.StandardInput.Flush()
    }
  }
  Start-Sleep -Milliseconds 300
}

# Let output drain, then record exit.
$proc.WaitForExit()
Write-Log "--- flutter run exited (code $($proc.ExitCode)) ---"
