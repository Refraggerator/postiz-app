#!/usr/bin/env bash
# Redeploys Postiz with the newest image. Runs as the forced command of the
# GitHub Actions deploy key (see btd/README.md), so it takes no input.
set -euo pipefail

cd /home/ubuntu/postiz

exec 9>/tmp/postiz-deploy.lock
if ! flock -n 9; then
  echo "Another deploy is running" >&2
  exit 1
fi

docker compose pull postiz
docker compose up -d

for _ in $(seq 1 60); do
  code="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:5000/ || true)"
  case "$code" in
    2??|3??)
      echo "Postiz is up (HTTP $code)"
      docker image prune -f > /dev/null
      exit 0
      ;;
  esac
  sleep 5
done

echo "Health check failed, last log lines:" >&2
docker compose logs --tail 80 postiz >&2
exit 1
