#!/bin/bash
# Ensure docker + AIOStreams are up, then wait until the app is actually serving.
systemctl start docker 2>/dev/null
cd /opt/stremio-stack && docker compose up -d 2>/dev/null
echo "ip=$(hostname -I | awk '{print $1}')"
echo "docker=$(systemctl is-active docker 2>/dev/null)"
echo "status=$(docker inspect -f '{{.State.Status}}' aiostreams 2>/dev/null)"
echo "restarts=$(docker inspect -f '{{.RestartCount}}' aiostreams 2>/dev/null)"
ready=no
for i in $(seq 1 40); do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 4 http://localhost:3000/manifest.json 2>/dev/null)
  if [ "$code" = "200" ]; then echo "ready_after=$((i*2))s"; ready=yes; break; fi
  sleep 2
done
echo "ready=$ready"
echo "final_http=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://localhost:3000/manifest.json 2>/dev/null)"
echo "DONE"
