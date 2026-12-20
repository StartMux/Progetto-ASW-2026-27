#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
./do-init-albums.sh
./do-init-recensioni.sh
./do-init-connessioni.sh
