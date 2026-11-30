# G4: stage all tracked-worthy changes (.gitignore applies), refuse if anything looks like a secret, commit, push.
. "$PSScriptRoot\common.ps1"
Set-Location (Resolve-Path "$PSScriptRoot\..\..").Path
$out = "$LOGDIR\git_publish_changes.log"
"=== $(Get-Date) ===" | Out-File $out -Encoding utf8
function Run($a) { "> git $a" | Out-File $out -Append -Encoding utf8; cmd /c "git $a 2>&1" | Out-File $out -Append -Encoding utf8; return $LASTEXITCODE }
Run 'add -A' | Out-Null
$diff = cmd /c "git diff --cached -U0 2>&1" | Out-String
if ($diff -match 'atsk_[A-Za-z0-9]{10,}' -or $diff -match '(?i)apiKey\s*[:=]\s*["'']?[A-Za-z0-9]{24,}') {
  "ABORT: staged changes contain something that looks like an API key. Nothing committed." | Out-File $out -Append -Encoding utf8
  Run 'reset' | Out-Null; exit 1
}
Run 'diff --cached --stat' | Out-Null
$msg = Get-Content "$PSScriptRoot\commit_message.txt" -Raw
$tmp = [IO.Path]::GetTempFileName(); [IO.File]::WriteAllText($tmp, $msg, (New-Object Text.UTF8Encoding $false))
Run "commit -F `"$tmp`"" | Out-Null
Remove-Item $tmp
Run 'push origin main' | Out-Null
Run 'log --oneline -3' | Out-Null
Run 'ls-remote origin refs/heads/main' | Out-Null
Run 'status --short' | Out-Null
"=== END ===" | Out-File $out -Append -Encoding utf8
