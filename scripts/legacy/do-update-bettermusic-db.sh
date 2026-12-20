#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
./do-update-albums.sh
./do-update-recensioni.sh
./do-update-connessioni.sh
