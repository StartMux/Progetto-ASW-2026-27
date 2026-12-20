#!/bin/bash

# Get the directory where the script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Install/Upgrade Kafka using local chart
# Use upgrade --install to be idempotent
echo "Installing/Upgrading Kafka..."

kubectl create namespace kafka || true
helm upgrade --install kafka "$SCRIPT_DIR/helm/kafka" \
  --namespace kafka \
  -f "$SCRIPT_DIR/helm/my-kafka-values.yaml" -n kafka

# oppure: 
#helm install -f helm/my-kafka-values.yaml kafka oci://registry-1.docker.io/bitnamicharts/kafka -n kafka
# quella scaricata localmente è la versione 32.4.3 (Apache Kafka 4.0.0)
# scaricata con il comando helm pull oci://registry-1.docker.io/bitnamicharts/kafka --untar 
# questa è l'ultima versione "non sicura" (ora "legacy")
