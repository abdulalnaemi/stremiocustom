# Stremio + Real-Debrid home stack (AIOStreams)

A lean, self-hosted Stremio setup. One container — **AIOStreams** — aggregates your
scrapers, de-duplicates results, applies your filters (1080p, ~4 GB cap), and talks to
Real-Debrid. Result: one clean stream list per title, fast and consistent, plus Trakt
for cross-device watch tracking and discovery.

This folder is **portable** — it runs identically on this test machine and on your home server.

## What's in here
- `compose.yaml` — the AIOStreams service definition
- `.env.example` — bootstrap settings template (copy to `.env`)
- `test-stack.ps1` — one-command health check
- `data/` — created on first run; holds the SQLite config DB (your encrypted RD key, etc.)

## Prerequisites
- **Docker Desktop** (WSL2 backend) on whichever machine runs this. Free for personal use.
  Install it, reboot, and confirm it's running (whale icon in the system tray).
  - ⚠️ On locked-down/Enterprise Windows (and some VMs) Docker Desktop's installer may abort
    with code `-5`. If so, use **Docker Engine inside WSL2** instead — see **[DEPLOY.md](DEPLOY.md)**,
    which is the authoritative, tested server-deployment guide (incl. LAN exposure for your TV).

## 1. Configure
1. Copy `.env.example` to `.env`.
2. Generate a `SECRET_KEY` (64 hex chars) and paste it in. PowerShell:
   ```powershell
   -join (1..32 | % { '{0:x2}' -f (Get-Random -Maximum 256) })
   ```
3. Set `BASE_URL`:
   - testing on this PC → `http://localhost:3000`
   - on the server → `http://<server-LAN-IP>:3000` (e.g. `http://192.168.1.50:3000`)

## 2. Start it
```powershell
docker compose up -d
docker compose logs -f aiostreams   # watch startup; Ctrl+C to stop watching
```

## 3. Test
```powershell
.\test-stack.ps1
# or against the server IP:
.\test-stack.ps1 -BaseUrl http://192.168.1.50:3000
```

## 4. Configure the addon (in your browser)
Open `http://localhost:3000/stremio/configure` (or the server IP) and:
1. **Services → Real-Debrid:** paste your RD API key (get it at https://real-debrid.com/apitoken).
   Stored encrypted in the DB — never in a file.
2. **Addons / Scrapers:** enable Torrentio + Comet (and MediaFusion if offered). These feed AIOStreams.
3. **Filters / Sorting** (this is what kills the clutter):
   - Resolutions: allow **1080p** (and 720p); block 4K/2160p — your sweet spot.
   - **Max size:** ~**5 GB** per movie (keeps you near 4 GB, well under your bandwidth).
   - Exclude junk: CAM / TS / SCREENER, and any unwanted languages.
   - Sort: **Cached first → resolution → seeders** (so the top hit is always an instant, right-sized 1080p).
   - De-duplicate: **on**.
4. **Trakt:** connect your Trakt account for synced continue-watching + history across devices.
5. Save → copy the **Install / manifest URL** it gives you.

## 5. Install in Stremio
- **On the TV:** Stremio → Add-ons → paste the manifest URL → Install.
  Use the **server LAN-IP** URL, since the TV reaches the server over the LAN.
- **On Windows (for testing):** Stremio desktop or https://web.stremio.com → Add-ons → paste the URL.

Then open any movie — the top stream should be a cached 1080p that plays instantly.

## Updating
```powershell
docker compose pull
docker compose up -d
```

## Deploying to the home server
1. Copy this whole folder to the server.
2. Install Docker Desktop there.
3. In `.env`, set `BASE_URL=http://<server-LAN-IP>:3000`.
4. Give the server a **static LAN IP** (or a DHCP reservation in your router) so the URL never changes.
5. Allow inbound **TCP 3000** on the server firewall for your LAN only.
6. `docker compose up -d`.
7. **Lock it down:** uncomment `AIOSTREAMS_AUTH` / `AIOSTREAMS_AUTH_ADMINS` in `.env`,
   set a strong password, then `docker compose up -d` again. (Stops anyone on your network
   from using your Real-Debrid key.)

### Auto-start note
Docker Desktop only runs while a user is **logged in**. For an always-on server, either keep
it logged in (with `restart: unless-stopped` the stack returns after reboots once Docker starts),
enable auto-login, or switch that box to **Docker Engine in WSL2** for true headless auto-start.

## Handy commands
```powershell
docker compose ps            # status
docker compose logs -f       # live logs
docker compose down          # stop & remove containers (data/ is kept)
docker compose restart       # restart
```
