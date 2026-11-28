# W5-W7: store one Cloudflare secret. YOU type the value at the hidden prompt.
# Nothing here is logged or written to a file.
param([Parameter(Mandatory)][ValidateSet('AT_USERNAME','AT_API_KEY','AT_WEBHOOK_TOKEN')][string]$Name)
. "$PSScriptRoot\worker_common.ps1"
"Setting Cloudflare secret $Name for worker 'mlinzi-sos'. Type or paste the value when asked (it stays hidden)."
if ($Name -eq 'AT_WEBHOOK_TOKEN') {
  "Tip: use a long random string (30+ letters and digits). You will paste the same string into the"
  "Africa's Talking delivery-report URL: https://<worker address>/atDeliveryReport?token=<this string>"
}
npx wrangler secret put $Name
Read-Host "Done. Press Enter to close"
