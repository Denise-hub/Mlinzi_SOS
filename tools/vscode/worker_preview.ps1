# W2b: read-only. Shows the Cloudflare login and exactly what W4 would publish (dry run, no upload).
. "$PSScriptRoot\worker_common.ps1"
$out = "$LOGDIR\worker_preview.log"
"=== $(Get-Date) ===" | Out-File $out -Encoding utf8
"--- whoami ---" | Out-File $out -Append -Encoding utf8
cmd /c "npx wrangler whoami 2>&1" | Out-File $out -Append -Encoding utf8
"--- deployments of mlinzi-sos (if it exists) ---" | Out-File $out -Append -Encoding utf8
cmd /c "npx wrangler deployments list --name mlinzi-sos 2>&1" | Select-Object -First 15 | Out-File $out -Append -Encoding utf8
"--- dry run (nothing uploaded) ---" | Out-File $out -Append -Encoding utf8
cmd /c "npx wrangler deploy --dry-run --outdir .wrangler\dry 2>&1" | Out-File $out -Append -Encoding utf8
"--- files in the bundle ---" | Out-File $out -Append -Encoding utf8
Get-ChildItem .wrangler\dry | ForEach-Object { "$($_.Name)  $($_.Length) bytes" } | Out-File $out -Append -Encoding utf8
"=== END ===" | Out-File $out -Append -Encoding utf8
