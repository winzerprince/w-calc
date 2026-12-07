#!/usr/bin/env bash
# Builds the website and deploys it to Cloudflare Pages (project "w-calc",
# served at https://w-calc.0xwinzer.com).
#
#   tool/deploy_web.sh            build + deploy
#   tool/deploy_web.sh --dry-run  build only (build/web), nothing uploaded
# Requires: `npx wrangler@3 login` once.
set -euo pipefail
cd "$(dirname "$0")/.."
DRY=false
[[ "${1:-}" == "--dry-run" ]] && DRY=true

# Start clean so no file from an older build is uploaded.
VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')
rm -rf build/web
flutter build web --release --no-web-resources-cdn --pwa-strategy=none \
  --dart-define=APP_VERSION="$VERSION"
OUT=build/web

# Cache: the page and bootstrap always fresh; versioned assets may be cached briefly.
cat > "$OUT/_headers" <<'H'
/
  Cache-Control: no-cache
/index.html
  Cache-Control: no-cache
/flutter_bootstrap.js
  Cache-Control: no-cache
/main.dart.js
  Cache-Control: public, max-age=300
/version.json
  Cache-Control: no-cache
/*
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin
H

# Newest version for the Android app's update check (menu red dot).
printf '{"version":"%s","url":"https://winzer-prince.itch.io/w-calc"}\n' "$VERSION" > "$OUT/version.json"

if $DRY; then echo "dry run: $OUT ready"; exit 0; fi
npx -y wrangler@3 pages deploy "$OUT" --project-name w-calc --branch main --commit-dirty=true
