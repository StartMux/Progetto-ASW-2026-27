#!/bin/bash

DB_POD=$(kubectl get pods -l app=recensioni-db -o jsonpath="{.items[0].metadata.name}")

if [ -z "$DB_POD" ]; then
    echo "Could not find recensioni-db pod."
    exit 1
fi

echo "🔌 Connecting to database pod: $DB_POD"
echo "   Database: recensioni"
echo "   User: postgres"
echo "   Password: postgres (if prompted)"

# Execute psql inside the container
kubectl exec -it "$DB_POD" -- psql -U postgres -d recensioni
