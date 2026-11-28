# G1: stage the project and check what would be committed. Does NOT commit or push.
. "$PSScriptRoot\common.ps1"
Set-Location (Resolve-Path "$PSScriptRoot\..\..").Path
$out = "$LOGDIR\git_prepare.log"
"=== $(Get-Date) ===" | Out-File $out -Encoding utf8
git fetch origin 2>&1 | Out-File $out -Append -Encoding utf8
"--- local vs origin/main ---" | Out-File $out -Append -Encoding utf8
git log --oneline -3 HEAD 2>&1 | Out-File $out -Append -Encoding utf8
git log --oneline -3 origin/main 2>&1 | Out-File $out -Append -Encoding utf8
git reset -q 2>&1 | Out-File $out -Append -Encoding utf8   # unstage only; files untouched
git add -A 2>&1 | Out-File $out -Append -Encoding utf8
"--- staged files ---" | Out-File $out -Append -Encoding utf8
git diff --cached --name-status 2>&1 | Out-File $out -Append -Encoding utf8
"--- staged size ---" | Out-File $out -Append -Encoding utf8
git diff --cached --stat 2>&1 | Select-Object -Last 1 | Out-File $out -Append -Encoding utf8
"--- secret scan of staged content ---" | Out-File $out -Append -Encoding utf8
$hits = git diff --cached -U0 -- . ':(exclude)tools/vscode/git_prepare.ps1' | Select-String -Pattern 'atsk_[A-Za-z0-9]{20,}|apiKey\s*[:=]\s*["''][A-Za-z0-9_\-]{24,}|AT_API_KEY\s*=\s*\S{10,}|BEGIN (RSA |EC )?PRIVATE KEY|"private_key"' 
if ($hits) { "POSSIBLE SECRETS: $($hits.Count) line(s) - files:" | Out-File $out -Append -Encoding utf8; git diff --cached --name-only -G 'atsk_|PRIVATE KEY|private_key|AT_API_KEY\s*=' -- . ':(exclude)tools/vscode/git_prepare.ps1' | Out-File $out -Append -Encoding utf8 } else { "none found" | Out-File $out -Append -Encoding utf8 }
"=== END ===" | Out-File $out -Append -Encoding utf8
