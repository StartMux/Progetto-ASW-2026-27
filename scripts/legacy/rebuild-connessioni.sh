#!/bin/bash
set -e
echo "🏗️ Rebuilding Connessioni..."
docker build -t connessioni:latest -f connessioni/Dockerfile .
echo "♻️ Restarting Connessioni..."
kubectl rollout restart deployment connessioni-service
