#!/usr/bin/env bash
# Unarchive, force Pages rebuild, verify dearmoneypr@hotmail.com is live.
# Leave the repo unarchived so Pages keeps updating.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> Unarchive (JSON boolean, not form string)"
gh api -X PATCH repos/hmelendezyambo/dear-money-legal \
  --input - <<<'{"archived":false}' \
  --jq '{archived,pushed_at,has_pages}'

echo "==> Confirm main has new email"
git fetch origin
git show origin/main:support.html | grep -E 'mailto:'

echo "==> Touch to force Pages rebuild"
date -u +"<!-- pages-rebuild %Y-%m-%dT%H:%M:%SZ -->" >> .pages-rebuild
git add .pages-rebuild
git commit -m "$(cat <<'EOF'
Force GitHub Pages rebuild for contact email update.

EOF
)" || true
git push origin main

echo "==> Wait for Pages"
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  sleep 5
  body=$(curl -sS -L -A 'Mozilla/5.0' 'https://hmelendezyambo.github.io/dear-money-legal/support.html' || true)
  if echo "$body" | grep -q 'dearmoneypr@hotmail.com'; then
    echo "OK: support.html serves dearmoneypr@hotmail.com"
    echo "$body" | grep -oE 'mailto:[^"]+' | sort -u
    exit 0
  fi
  if echo "$body" | grep -q 'hmelendezyambo@hotmail.com'; then
    echo "… still old email (attempt $i)"
  else
    echo "… no email match yet (attempt $i)"
  fi
done

echo "FAIL: Pages still not updated after ~60s. Check Settings → Pages."
exit 1
