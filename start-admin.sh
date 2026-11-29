#!/bin/bash
set -e
echo "=============================================================="
echo "  Easy Python — Starting Secure Java Admin Panel"
echo "=============================================================="

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/admin-panel"
chmod +x run.sh
./run.sh
