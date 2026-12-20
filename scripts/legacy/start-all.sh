#!/bin/bash
export SPRING_CLOUD_CONSUL_DISCOVERY_IP_ADDRESS=$(hostname -I | awk '{print $1}')
export SPRING_CLOUD_CONSUL_DISCOVERY_PREFER_IP_ADDRESS=true
echo "Using IP: $SPRING_CLOUD_CONSUL_DISCOVERY_IP_ADDRESS"


echo "=== Starting Consul ==="
./start-consul.sh

echo "Waiting 10 seconds for Consul..."
sleep 10

echo "=== Starting BetterMusic Services ==="
./start-bettermusic.sh

echo "Waiting 30 seconds for Services to startup..."
sleep 30

echo "=== Initializing Databases ==="
./do-init-bettermusic-db.sh

echo "=== BetterMusic All Started ==="
echo "Application running. Background process will keep alive."
tail -f /dev/null

