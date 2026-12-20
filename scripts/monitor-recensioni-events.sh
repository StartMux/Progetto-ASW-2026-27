#!/bin/bash

TOPIC="recensioni"

echo "📡 Monitoring Kafka topic '$TOPIC' for events..."
echo "   (Ctrl+C to stop)"

# Run kcat in consumer mode
kubectl run --rm -i --image=edenhill/kcat:1.7.1 kcat-consumer-$$ --restart=Never -- \
  kcat -b kafka.kafka.svc.cluster.local:9092 -t "$TOPIC" -C -o end
