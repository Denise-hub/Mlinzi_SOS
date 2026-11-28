# W2c: read-only Cloudflare inspection of the mlinzi-sos Worker. Secret NAMES only, never values.
. "$PSScriptRoot\worker_common.ps1"
$out = "$LOGDIR\worker_inspect.log"
"=== $(Get-Date) ===" | Out-File $out -Encoding utf8
foreach ($cmd in @(
  'npx wrangler deployments list --name mlinzi-sos',
  'npx wrangler versions list --name mlinzi-sos',
  'npx wrangler secret list --name mlinzi-sos',
  'npx wrangler versions view a23f396c-47b2-4888-bc74-7bcf01bdff51 --name mlinzi-sos',
  'npx wrangler versions view d519d279-f590-499f-82ca-ac022d8eda00 --name mlinzi-sos')) {
  "--- $cmd ---" | Out-File $out -Append -Encoding utf8
  cmd /c "$cmd 2>&1" | Out-File $out -Append -Encoding utf8
}
"=== END ===" | Out-File $out -Append -Encoding utf8
