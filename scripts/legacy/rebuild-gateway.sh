#!/bin/bash
set -e
echo "🏗️ Rebuilding API Gateway..."
docker build -t api-gateway:latest -f api-gateway/Dockerfile .
echo "♻️ Restarting API Gateway..."
kubectl rollout restart deployment api-gateway
