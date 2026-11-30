# W5-W7: store one Cloudflare secret. W5/W6: YOU type the value at the hidden prompt. W7: generated here.
# Nothing here is logged or written to a file.
param([Parameter(Mandatory)][ValidateSet('AT_USERNAME','AT_API_KEY','AT_WEBHOOK_TOKEN')][string]$Name)
. "$PSScriptRoot\worker_common.ps1"
"Setting Cloudflare secret $Name for worker 'mlinzi-sos'. Type or paste the value when asked (it stays hidden)."
if ($Name -eq 'AT_WEBHOOK_TOKEN') {
  # Generate a random 40-character token, store it directly, and put the full delivery-report URL
  # on the clipboard for the Africa's Talking dashboard. Not written to any file or log.
  $chars = [char[]]'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789'
  $bytes = New-Object byte[] 40; [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
  $tok = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
  $tok | npx wrangler secret put $Name
  if ($LASTEXITCODE -eq 0) {
    ""
    Read-Host "Stored. Press Enter to copy the delivery-report URL to your clipboard"
    Set-Clipboard -Value "https://mlinzi-sos.denmaombi.workers.dev/atDeliveryReport?token=$tok"
    "Copied. Paste it into Africa's Talking: SMS > SMS Callback URLs > Delivery Reports."
    "(It is not shown here or saved anywhere. Re-run W7 to make a new one if needed.)"
  }
  $tok = $null
  Read-Host "Press Enter to close"
  exit
}
npx wrangler secret put $Name
Read-Host "Done. Press Enter to close"
