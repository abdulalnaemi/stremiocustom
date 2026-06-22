#requires -Version 5
<#
  test-stack.ps1 - quick health check for the AIOStreams stack.

  Usage:
    .\test-stack.ps1
    .\test-stack.ps1 -BaseUrl http://192.168.1.50:3000
    .\test-stack.ps1 -Manifest "http://localhost:3000/stremio/<config>/manifest.json"
#>
param(
  [string]$BaseUrl  = "http://localhost:3000",
  [string]$Manifest = ""
)

$pass = 0; $fail = 0
function Ok($m){ Write-Host "  [PASS] $m" -ForegroundColor Green; $script:pass++ }
function No($m){ Write-Host "  [FAIL] $m" -ForegroundColor Red;   $script:fail++ }

Write-Host "`n== AIOStreams stack test ==" -ForegroundColor Cyan

# 1) Docker present?
Write-Host "`n1) Docker"
$dv = docker version --format '{{.Server.Version}}' 2>$null
if ($dv) { Ok "Docker engine $dv" } else { No "Docker not found / not running" }

# 2) Container running?
Write-Host "`n2) Container"
$state = docker inspect -f '{{.State.Status}}' aiostreams 2>$null
if     ($state -eq 'running') { Ok "container 'aiostreams' is running" }
elseif ($state)               { No "container 'aiostreams' state: $state" }
else                          { No "container 'aiostreams' not found (run: docker compose up -d)" }

# 3) Dashboard reachable?
Write-Host "`n3) Dashboard ($BaseUrl)"
try {
  $r = Invoke-WebRequest -Uri "$BaseUrl/stremio/configure" -UseBasicParsing -TimeoutSec 10
  if ($r.StatusCode -eq 200) { Ok "configure page responded 200" }
  else { No "configure page status $($r.StatusCode)" }
} catch { No "could not reach $BaseUrl  ($($_.Exception.Message))" }

# 4) Manifest (optional - pass -Manifest <url> after you've configured the addon)
if ($Manifest) {
  Write-Host "`n4) Manifest"
  try {
    $m = Invoke-RestMethod -Uri $Manifest -TimeoutSec 15
    if ($m.id) { Ok "manifest OK - id=$($m.id), name=$($m.name)" }
    else { No "manifest fetched but missing 'id' field" }
  } catch { No "manifest fetch failed ($($_.Exception.Message))" }
} else {
  Write-Host "`n4) Manifest - skipped (pass -Manifest <url> after configuring)" -ForegroundColor DarkGray
}

Write-Host "`n== Result: $pass passed, $fail failed ==`n" -ForegroundColor Cyan
if ($fail -gt 0) { exit 1 } else { exit 0 }
