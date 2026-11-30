# G3: commit only config/gateway.json (public gateway URL, no secrets) and push.
. "$PSScriptRoot\common.ps1"
Set-Location (Resolve-Path "$PSScriptRoot\..\..").Path
$out = "$LOGDIR\git_publish_config.log"
"=== $(Get-Date) ===" | Out-File $out -Encoding utf8
function Run($a) { "> git $a" | Out-File $out -Append -Encoding utf8; cmd /c "git $a 2>&1" | Out-File $out -Append -Encoding utf8; return $LASTEXITCODE }
$hit = Select-String -Path config/gateway.json -Pattern 'atsk_|AT_API_KEY|apiKey' -Quiet
if ($hit) { "ABORT: secret-like text in config/gateway.json" | Out-File $out -Append -Encoding utf8; exit 1 }
Run 'add config/gateway.json' | Out-Null
Run 'commit -m "Point the app at the deployed Cloudflare gateway" -m "config/gateway.json now holds the public workers.dev URL. No secrets."' | Out-Null
Run 'push origin main' | Out-Null
Run 'log --oneline -3' | Out-Null
Run 'ls-remote origin refs/heads/main' | Out-Null
Run 'status --short' | Out-Null
"=== END ===" | Out-File $out -Append -Encoding utf8
