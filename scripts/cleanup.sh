#!/bin/zsh

echo "=== PUBINFO CLEANUP ==="

echo "Removing .dat files..."
find . -maxdepth 1 -type f -name "*.dat" -delete

echo "Removing .lob files..."
find . -maxdepth 1 -type f -name "*.lob" -delete

echo "Removing leftover logs..."
find . -maxdepth 1 -type f \( -name "*.log" -o -name "*.txt" \) -delete

echo "Cleanup complete."

