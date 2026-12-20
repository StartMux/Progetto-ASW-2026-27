#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-${BETTERMUSIC_MODE:-kafka}}"
case "$mode" in
    rest|kafka) export BETTERMUSIC_MODE="$mode" ;;
    *) echo "Uso: $0 [rest|kafka]" >&2; exit 2 ;;
esac
docker compose up -d --wait --wait-timeout 360
