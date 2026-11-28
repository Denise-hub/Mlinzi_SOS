# flutter pub get + analyze + unit tests, output saved for review.
. "$PSScriptRoot\common.ps1"
$root = Resolve-Path "$PSScriptRoot\..\.."
Set-Location $root
Start-Transcript -Path "$LOGDIR\analyze_test.log" -Force | Out-Null
"=== $(Get-Date) ==="
"--- pub get ---"; Exec-Native flutter pub get
"--- analyze ---"; Exec-Native flutter analyze --no-fatal-infos
"--- test ---"; Exec-Native flutter test --reporter expanded
"=== END ==="
Stop-Transcript | Out-Null
