#!/usr/bin/env bash
# Sets one secret in /home/ubuntu/postiz/.env. The value is read from stdin, so
# it never shows up in the command line, shell history or a chat.
#
# From Windows (PowerShell), the value is typed into a hidden prompt:
#   $s = Read-Host "Wert" -AsSecureString; [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)) | ssh -i <key> ubuntu@89.168.110.91 /home/ubuntu/postiz/set-secret.sh FACEBOOK_APP_SECRET
set -euo pipefail
umask 077

name="${1:-}"
case "$name" in
  FACEBOOK_APP_SECRET|TIKTOK_CLIENT_ID|TIKTOK_CLIENT_SECRET|YOUTUBE_CLIENT_ID|YOUTUBE_CLIENT_SECRET|OPENAI_API_KEY|INSTAGRAM_FALLBACK_ACCOUNT_IDS) ;;
  *) echo "Unbekannte Variable: '$name'" >&2; exit 1 ;;
esac

IFS= read -r value || true
value="${value%$'\r'}"
if [ -z "$value" ] || [[ "$value" =~ [^A-Za-z0-9._,:-] ]]; then
  echo "Wert ist leer oder enthaelt unerlaubte Zeichen - nichts geaendert" >&2
  exit 1
fi

cd /home/ubuntu/postiz
tmp="$(mktemp .env.XXXXXX)"
if grep -q "^${name}=" .env; then
  awk -v n="$name" -v v="$value" 'BEGIN { FS = OFS = "=" } $1 == n { print n "=" v; next } { print }' .env > "$tmp"
else
  cp .env "$tmp"
  printf '%s=%s\n' "$name" "$value" >> "$tmp"
fi
chmod 600 "$tmp"
mv "$tmp" .env
echo "$name gesetzt (${#value} Zeichen)."

if docker ps --format '{{.Names}}' | grep -qx postiz; then
  docker compose up -d postiz > /dev/null 2>&1 && echo "Postiz mit neuem Wert neu gestartet."
fi
