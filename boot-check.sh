#!/bin/bash
echo "=== systemd state ==="
systemctl is-system-running 2>&1 || true
echo "=== /mnt/c ==="
mountpoint -q /mnt/c && echo "MNT_OK" || echo "MNT_NO"
echo "=== enable+start docker ==="
systemctl enable --now docker 2>&1 | tail -3
sleep 3
echo "docker_active=$(systemctl is-active docker 2>&1)"
echo "=== compose up ==="
cd /opt/stremio-stack && docker compose up -d 2>&1 | tail -4
sleep 6
echo "=== verify ==="
echo "status=$(docker inspect -f '{{.State.Status}}' aiostreams 2>/dev/null)"
echo "restarts=$(docker inspect -f '{{.RestartCount}}' aiostreams 2>/dev/null)"
echo "http_root=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 http://localhost:3000/ 2>/dev/null)"
echo "http_manifest=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 http://localhost:3000/manifest.json 2>/dev/null)"
echo "=== DONE ==="
