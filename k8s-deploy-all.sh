#!/bin/bash
set -e

# Keep window open on error
trap 'echo "Error occurred! Press enter to exit..."; read' ERR

# Navigate to script directory to allow running from anywhere
cd "$(dirname "$0")" || exit

# Use current directory
SCRIPT_DIR="."


# 0.5. Build Docker Images
echo "   - Building album..."
docker build -t album:latest -f album/Dockerfile .
echo "   - Building recensioni..."
docker build -t recensioni:latest -f recensioni/Dockerfile .
echo "   - Building connessioni..."
docker build -t connessioni:latest -f connessioni/Dockerfile .
echo "   - Building recensioni-seguite..."
docker build -t recensioni-seguite:latest -f recensioni-seguite/Dockerfile .
echo "   - Building api-gateway..."
docker build -t api-gateway:latest -f api-gateway/Dockerfile .


kubectl create namespace kafka 2>/dev/null || true
helm upgrade --install kafka "$SCRIPT_DIR/kafka/kubernetes/helm/kafka" \
  --namespace kafka \
  -f "$SCRIPT_DIR/kafka/kubernetes/helm/my-kafka-values.yaml"


kubectl wait --for=condition=ready --timeout=180s pod -l app.kubernetes.io/name=kafka -n kafka


# 2. Deploy Databases
kubectl apply -f "$SCRIPT_DIR/kubernetes/postgres/"

# 3. Wait for Databases to be ready
kubectl wait --for=condition=available --timeout=120s \
  deployment/album-db \
  deployment/recensioni-db \
  deployment/connessioni-db \
  deployment/recensioni-seguite-db


# 4. Deploy Applications
kubectl apply -f "$SCRIPT_DIR/kubernetes/apps/"
kubectl apply -f "$SCRIPT_DIR/kubernetes/kafka-ui.yaml"

kubectl wait --for=condition=available --timeout=120s deployment/api-gateway

# 5. Deploy Ingress
kubectl apply -f "$SCRIPT_DIR/kubernetes/ingress.yaml"


echo "Deployment Completed Successfully!"
echo "Access Points:"
echo "API Gateway:  http://localhost:8080"
echo "Kafka UI:     http://localhost:8090"

