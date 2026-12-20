#!/bin/bash
set -e
echo "🏗️ Rebuilding Album..."
docker build -t album:latest -f album/Dockerfile .
echo "🏗️ Rebuilding Recensioni..."
docker build -t recensioni:latest -f recensioni/Dockerfile .
echo "🏗️ Rebuilding Connessioni..."
docker build -t connessioni:latest -f connessioni/Dockerfile .
echo "🏗️ Rebuilding Recensioni Seguite..."
docker build -t recensioni-seguite:latest -f recensioni-seguite/Dockerfile .

echo "♻️ Restarting Deployments..."
kubectl rollout restart deployment album-service recensioni-service connessioni-service recensioni-seguite-service
