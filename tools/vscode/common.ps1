# Shared paths for Mlinzi SOS VS Code tasks (no app code is touched)
$ErrorActionPreference = 'Continue'
$SDK = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$FLUTTER = Join-Path $env:USERPROFILE 'flutter\bin'
$env:PATH = "$FLUTTER;$SDK\platform-tools;$SDK\emulator;$SDK\cmdline-tools\latest\bin;$env:PATH"
# HOME may be set by other tools; pin the AVD folder so the emulator finds Pixel_7
$env:ANDROID_AVD_HOME = Join-Path $env:USERPROFILE '.android\avd'
$LOGDIR = Join-Path $PSScriptRoot 'logs'
New-Item -ItemType Directory -Force -Path $LOGDIR | Out-Null
function Exec-Native { $exe=$args[0]; $rest=@($args | Select-Object -Skip 1); & $exe @rest 2>&1 | ForEach-Object { "$_" } | Out-Host }
