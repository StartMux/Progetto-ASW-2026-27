#!/bin/bash
set -e
echo "🏗️ Rebuilding Recensioni..."
docker build -t recensioni:latest -f recensioni/Dockerfile .
echo "♻️ Restarting Recensioni..."
kubectl rollout restart deployment recensioni-service
