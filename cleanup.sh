#!/bin/bash
set -e

echo "=== Cleanup Script ==="
echo "This will:"
echo "  - Stop and remove Docker containers"
echo "  - Delete zoo_data directory (OpenObserve data)"
echo "  - Remove syslog-ng.conf"
echo ""
read -p "Are you sure you want to proceed? (y/N): " confirm

if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""
echo "Stopping Docker containers..."
docker compose down

echo "Removing zoo_data directory..."
rm -rf zoo_data

echo "Removing syslog-ng.conf..."
rm -f syslog-ng.conf

echo
rm  -f .env

echo ""
echo "✓ Cleanup complete!"
echo "You can now run ./deploy.sh to start fresh."
