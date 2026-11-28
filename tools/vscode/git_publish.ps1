# G2: commit the staged project, merge GitHub's main (keeping the new README), push.
. "$PSScriptRoot\common.ps1"
Set-Location (Resolve-Path "$PSScriptRoot\..\..").Path
$out = "$LOGDIR\git_publish.log"
"=== $(Get-Date) ===" | Out-File $out -Encoding utf8
function Run($a) { "> git $a" | Out-File $out -Append -Encoding utf8; cmd /c "git $a 2>&1" | Out-File $out -Append -Encoding utf8; return $LASTEXITCODE }
Run 'add -A' | Out-Null
Run 'commit -m "Cloudflare SMS gateway, offline-first alert queue and truthful delivery statuses" -m "backend/worker: Cloudflare Worker (Firebase ID-token auth, Firestore contacts as the user, Durable Object SQLite delivery tracking, Africa''s Talking delivery reports). App: one route for SOS, location updates, overdue and all-clear (gateway first, SIM fallback, never on the emulator), offline queue with background retries, honest status wording. README rewritten."' | Out-Null
$m = Run 'merge origin/main --no-edit -m "Merge GitHub README edit"'
if ($m -ne 0) {
  # The only expected conflict is README.md: the new README already carries the corrected French text.
  Run 'checkout --ours README.md' | Out-Null
  Run 'add README.md' | Out-Null
  Run 'commit --no-edit' | Out-Null
}
Run 'status --short' | Out-Null
Run 'log --oneline -4' | Out-Null
Run 'push origin main' | Out-Null
Run 'ls-remote origin refs/heads/main' | Out-Null
Run 'rev-parse HEAD' | Out-Null
"=== END ===" | Out-File $out -Append -Encoding utf8
