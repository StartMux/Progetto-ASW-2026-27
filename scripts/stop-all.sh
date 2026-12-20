#!/bin/bash
# BetterCallMusic - Stop All Script
# Stops all Kubernetes deployments and databases

echo "Stopping BetterCallMusic..."
echo ""

# Stop application services
echo "Stopping application services..."
kubectl delete deployment album-service --ignore-not-found
kubectl delete deployment recensioni-service --ignore-not-found
kubectl delete deployment connessioni-service --ignore-not-found
kubectl delete deployment recensioni-seguite-service --ignore-not-found
kubectl delete deployment api-gateway --ignore-not-found

# Stop databases
echo "Stopping databases..."
kubectl delete deployment album-db --ignore-not-found
kubectl delete deployment recensioni-db --ignore-not-found
kubectl delete deployment connessioni-db --ignore-not-found
kubectl delete deployment recensioni-seguite-db --ignore-not-found

# Stop Kafka UI if exists
echo "Stopping Kafka UI..."
kubectl delete deployment kafka-ui --ignore-not-found

# Stop services
echo "Deleting services..."
kubectl delete service album-service --ignore-not-found
kubectl delete service recensioni-service --ignore-not-found
kubectl delete service connessioni-service --ignore-not-found
kubectl delete service recensioni-seguite-service --ignore-not-found
kubectl delete service api-gateway --ignore-not-found
kubectl delete service album-db --ignore-not-found
kubectl delete service recensioni-db --ignore-not-found
kubectl delete service connessioni-db --ignore-not-found
kubectl delete service recensioni-seguite-db --ignore-not-found
kubectl delete service kafka-ui --ignore-not-found

echo ""
echo "Remaining pods:"
kubectl get pods 2>/dev/null || echo "  No pods in default namespace"

echo ""
echo "Kafka is still running in namespace 'kafka'."
echo "   To stop Kafka too, run:"
echo "   helm uninstall kafka -n kafka"

echo ""
echo "BetterCallMusic stopped!"
