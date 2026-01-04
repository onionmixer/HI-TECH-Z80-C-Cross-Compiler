#!/bin/bash
# verify-archive.sh - Verify Microchip_Hitech_C_Z80.zip integrity
#
# Usage: ./scripts/verify-archive.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ARCHIVE="$PROJECT_DIR/Microchip_Hitech_C_Z80.zip"

# Known good SHA-256 checksum
EXPECTED_SHA256="08d67ff62a360d407c89e5e3c9a87aafdf46e0ab9fcd1fc2c732c63fd07a16f8"

echo "=== HI-TECH Z80 C Compiler Archive Verification ==="
echo ""

if [ ! -f "$ARCHIVE" ]; then
    echo "ERROR: Archive not found: $ARCHIVE"
    exit 1
fi

echo "Archive: $ARCHIVE"
echo "Size: $(stat -c %s "$ARCHIVE") bytes"
echo ""

echo "Calculating SHA-256 checksum..."
ACTUAL_SHA256=$(sha256sum "$ARCHIVE" | cut -d' ' -f1)

echo "Expected: $EXPECTED_SHA256"
echo "Actual:   $ACTUAL_SHA256"
echo ""

if [ "$EXPECTED_SHA256" = "$ACTUAL_SHA256" ]; then
    echo "✓ Archive integrity VERIFIED"
    exit 0
else
    echo "✗ Archive integrity FAILED - checksum mismatch!"
    exit 1
fi
