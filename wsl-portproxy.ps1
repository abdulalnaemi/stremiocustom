# Refresh the Windows -> WSL2 port-proxy for AIOStreams.
# Run ELEVATED (Task Scheduler: At startup, "Run with highest privileges").
# Needed only for the WSL2-Docker (Option B) deployment, so the TV can reach the addon.

$ErrorActionPreference = "Stop"
$port = 3000

# Make sure docker + the stack are up inside WSL, then read the VM's current IP.
wsl -d Ubuntu -u root -- sh -c "service docker start >/dev/null 2>&1; cd /opt/stremio-stack && docker compose up -d >/dev/null 2>&1; sleep 3"
$wslip = (wsl -d Ubuntu hostname -I).Trim().Split(" ")[0]
if (-not $wslip) { throw "Could not determine WSL IP" }

# Reset and (re)create the port-proxy on all interfaces.
cmd /c "netsh interface portproxy delete v4tov4 listenaddress=0.0.0.0 listenport=$port" 2>$null | Out-Null
cmd /c "netsh interface portproxy add v4tov4 listenaddress=0.0.0.0 listenport=$port connectaddress=$wslip connectport=$port"

# Ensure a firewall allow rule exists (idempotent-ish).
$exists = cmd /c "netsh advfirewall firewall show rule name=`"AIOStreams $port`"" 2>$null
if ($exists -notmatch "AIOStreams") {
    cmd /c "netsh advfirewall firewall add rule name=`"AIOStreams $port`" dir=in action=allow protocol=TCP localport=$port" | Out-Null
}

Write-Host "Port-proxy active: 0.0.0.0:$port -> ${wslip}:$port"
Write-Host "Set BASE_URL in .env to http://<this-server-LAN-IP>:$port"
