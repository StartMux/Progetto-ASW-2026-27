#!/bin/bash
# scripts/test-kafka.sh

NAMESPACE="kafka"
CLIENT_POD="kafka-client"
TOPIC="health-check"
MESSAGE="Kafka-Health-Check-$(date +%s)"
BOOTSTRAP="kafka.kafka.svc.cluster.local:9092"

echo "Testing Kafka Connectivity..."

if ! kubectl get namespace $NAMESPACE > /dev/null 2>&1; then
    echo "Namespace $NAMESPACE does not exist!"
    exit 1
fi

if ! kubectl get pod $CLIENT_POD -n $NAMESPACE > /dev/null 2>&1; then
    echo "Creating kafka-client pod (this may take a moment)..."
    kubectl run $CLIENT_POD --restart='Never' --image docker.io/bitnamilegacy/kafka:4.0.0-debian-12-r10 --namespace $NAMESPACE --command -- sleep infinity
    echo "Waiting for pod to be ready..."
    kubectl wait --for=condition=ready pod/$CLIENT_POD -n $NAMESPACE --timeout=60s
else
    if [[ $(kubectl get pod $CLIENT_POD -n $NAMESPACE -o jsonpath='{.status.phase}') != "Running" ]]; then
         echo "Waiting for existing kafka-client pod to be ready..."
         kubectl wait --for=condition=ready pod/$CLIENT_POD -n $NAMESPACE --timeout=60s
    fi
fi

echo "Sending message: '$MESSAGE' to topic '$TOPIC'..."
# Send message
kubectl exec -n $NAMESPACE $CLIENT_POD -- bash -c \
    "echo '$MESSAGE' | kafka-console-producer.sh --bootstrap-server $BOOTSTRAP --topic $TOPIC" || { echo "Failed to produce message"; exit 1; }

echo "Receiving message..."
RECEIVED=$(kubectl exec -n $NAMESPACE $CLIENT_POD -- timeout 10 kafka-console-consumer.sh --bootstrap-server $BOOTSTRAP --topic $TOPIC --from-beginning 2>/dev/null | grep -m 1 "$MESSAGE")

if [[ "$RECEIVED" == *"$MESSAGE"* ]]; then
    echo "Kafka Verify Passed: Content '$RECEIVED' matched!"
else
    echo "Kafka Verify Failed: Message not received. Output: $RECEIVED"
    exit 1
fi
