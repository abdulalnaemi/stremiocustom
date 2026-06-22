# Deploying the Stremio + Real-Debrid stack to your home server

Validated guide for running the AIOStreams stack on your always-on **Windows** home
server so your **TV's Stremio** can use it over the LAN.

## Proven on the test bench (2026-06-22)
- AIOStreams runs persistently (Docker, systemd-managed in WSL2) and serves its manifest.
- Configured with your Real-Debrid key + Torrentio, its stream endpoint returned **112
  streams** for a movie — including **cached `[RD+]` 1080p** results with playable URLs.
- With the **1080p / ≤5 GB / cached-first** filters applied (see `aiostreams-config.example.json`),
  the query returned **56 streams, every one 1080p**, top results all cached, top pick ~1.6 GB.
- The top pick was **resolved and byte-verified**: it 302s to a real Real-Debrid CDN link
  (`HTTP 200`, `Accept-Ranges: bytes`, correct size) and the first bytes are a valid MP4/MKV
  signature — i.e. it genuinely streams. **Press play → instant, right-sized 1080p.**

## Two realities I hit (so you don't)
1. **Docker Desktop may refuse to install** on a locked-down box. On the test bench (a
   Win10 **Enterprise** VM) its installer aborts instantly with code `-5`, regardless of
   admin/flags. If your real server is a normal Windows box, Docker Desktop is simplest —
   try it first. If it also fails, use **Docker Engine in WSL2** (Option B).
2. **WSL2 services are NOT on your LAN by default.** With Option B, the TV cannot reach
   `http://<server>:3000` until you add a Windows **port-proxy** (below). Most guides miss this.

---

## Option A - Docker Desktop (try first on a normal server)
1. Install Docker Desktop, reboot, confirm it's running (tray whale).
2. Copy the `stremio-stack` folder to the server.
3. Edit `.env`: keep `SECRET_KEY`, set `BASE_URL=http://<server-LAN-IP>:3000`.
4. `docker compose up -d`.
5. Docker Desktop binds to the Windows host directly, so the TV reaches
   `http://<server-LAN-IP>:3000` with **no** port-proxy. Jump to **Configure AIOStreams**.

---

## Option B - Docker Engine in WSL2 (validated; use if Docker Desktop won't install)
Exactly what ran on the test bench.

1. **WSL2 + Ubuntu:** `wsl --install -d Ubuntu` (reboot if prompted).
2. **systemd + automount** - create `/etc/wsl.conf`:
   ```
   [boot]
   systemd=true
   [automount]
   enabled=true
   options=metadata
   ```
   then `wsl --shutdown` and reopen Ubuntu. (Write this file as LF, not CRLF.)
3. **Docker Engine:**
   ```
   sudo apt-get update && sudo apt-get install -y docker.io docker-compose-v2
   sudo systemctl enable --now docker
   ```
4. **Project into WSL-native FS** (faster; avoids SQLite-on-/mnt/c locking):
   ```
   sudo mkdir -p /opt/stremio-stack
   sudo cp /mnt/c/Users/<you>/Documents/stremio-stack/compose.yaml /opt/stremio-stack/
   sudo cp /mnt/c/Users/<you>/Documents/stremio-stack/.env        /opt/stremio-stack/
   ```
   Set `.env` `BASE_URL=http://<server-LAN-IP>:3000`.
5. `cd /opt/stremio-stack && sudo docker compose up -d`.

### Keep it always-on
WSL2 shuts the VM down when no session is attached. Create a **Task Scheduler** task
(trigger: At log on / At startup; "Run with highest privileges") that runs:
```
wsl.exe -d Ubuntu -u root -- sh -c "service docker start; sleep infinity"
```
With Docker enabled via systemd and the container's `restart: unless-stopped`, the stack
returns automatically after reboots once the VM is up.

### Expose to the LAN (REQUIRED for Option B so the TV can connect)
Forward the Windows host's port 3000 to the WSL2 VM. The included **`wsl-portproxy.ps1`**
does this and re-points it at the current WSL IP (which changes per reboot). Add a second
Task Scheduler task (At startup, highest privileges):
```
powershell -ExecutionPolicy Bypass -File C:\path\to\stremio-stack\wsl-portproxy.ps1
```
After that, the TV reaches the addon at `http://<server-LAN-IP>:3000`.

---

## Configure AIOStreams
Open `http://<server-LAN-IP>:3000/stremio/configure` and:
1. **Services -> Real-Debrid:** paste your RD API key (real-debrid.com/apitoken).
2. **Add-ons:** enable **Torrentio** (add Comet / MediaFusion for more coverage).
3. **Filters / Sorting** (your sweet spot):
   - Resolutions: allow **1080p** (+720p); exclude 2160p/4K.
   - **Max size ~5 GB.**
   - Exclude CAM / TS / SCREENER; set language prefs.
   - Sort **Cached first -> resolution -> seeders** (top result = instant 1080p).
4. **Trakt:** connect for synced continue-watching + discovery.
5. Copy the **Install / manifest URL**.

> Advanced / scriptable: the same config can be created via `POST /api/v1/user` with
> `{config, password}` - see `aiostreams-config.example.json` for the exact validated
> JSON. The response gives `{uuid, encryptedPassword}`; install URL = `/stremio/<uuid>/manifest.json`.

## Install on the TV
Stremio -> Add-ons -> paste the manifest URL -> Install. Open a movie; the top result
should be a cached 1080p that plays instantly. **Wire the TV with Ethernet** for smooth playback.

## Maintenance
- Update: `docker compose pull && docker compose up -d`
- Logs: `docker logs aiostreams`
- Health: `test-stack.ps1 -BaseUrl http://<server-LAN-IP>:3000`
- Lock down (LAN hygiene): set `AIOSTREAMS_AUTH` in `.env` so only you can open the dashboard.
