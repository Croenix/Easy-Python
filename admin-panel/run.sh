#!/bin/bash
set -e

echo "=============================================================="
echo "  Compiling and Starting Easy Python Java Admin Server..."
echo "=============================================================="

mkdir -p bin
javac -d bin src/com/easypython/admin/config/*.java src/com/easypython/admin/security/*.java src/com/easypython/admin/service/*.java src/com/easypython/admin/handlers/*.java src/com/easypython/admin/*.java
echo "Starting Easy Python Admin Server on http://localhost:8085 ..."
java -cp bin com.easypython.admin.AdminServer
