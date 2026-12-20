#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose build album connessioni recensioni recensioni-seguite api-gateway
