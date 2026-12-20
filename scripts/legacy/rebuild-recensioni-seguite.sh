#!/bin/bash
set -e
echo "🏗️ Rebuilding Recensioni Seguite..."
docker build -t recensioni-seguite:latest -f recensioni-seguite/Dockerfile .
echo "♻️ Restarting Recensioni Seguite..."
kubectl rollout restart deployment recensioni-seguite-service
