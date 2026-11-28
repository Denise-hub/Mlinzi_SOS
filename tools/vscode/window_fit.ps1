# Positions the Pixel_7 emulator window to fit the screen. Writes Pixel_7.avd\emulator-user.ini (window settings only).
param([switch]$ShowOnly)
. "$PSScriptRoot\common.ps1"
Start-Transcript -Path "$LOGDIR\window_fit.log" -Force | Out-Null
"--- Medium_Phone emulator-user.ini (format reference) ---"
Get-Content "$env:USERPROFILE\.android\avd\Medium_Phone.avd\emulator-user.ini" | Out-Host
$f = "$env:USERPROFILE\.android\avd\Pixel_7.avd\emulator-user.ini"
"--- Pixel_7 emulator-user.ini now ---"
if (Test-Path $f) { Get-Content $f | Out-Host } else { '(none)' }
Add-Type -AssemblyName System.Windows.Forms
$wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
"WorkingArea: $wa"
if (-not $ShowOnly) {
  if (Get-Process qemu-system-x86_64 -ErrorAction SilentlyContinue) { 'Emulator running - stop it first so it does not overwrite this file on exit.' } else {
    # 2400 px tall device -> fit the working height with margin
    $scale = [math]::Round(($wa.Height - 60) / 2400, 3)
    $x = $wa.Right - [int](1080*$scale) - 120
    $keep = @(); if (Test-Path $f) { $keep = Get-Content $f | Where-Object { $_ -notmatch '^window\.(x|y|scale)\s*=' -and $_ -notmatch '^uuid = 1$' } }
if (-not ($keep -match '^uuid')) { $keep += "uuid = $([DateTimeOffset]::Now.ToUnixTimeMilliseconds())" }
if (-not ($keep -match '^resizable')) { $keep = @('resizable.config.id = -1','posture = 0') + $keep }
(@("window.x = $x", "window.y = $($wa.Top + 20)", ("window.scale = {0:F6}" -f $scale)) + $keep) | Set-Content $f -Encoding ASCII
    "--- written ---"; Get-Content $f | Out-Host
  }
}
"=== END ==="
Stop-Transcript | Out-Null
