#!/bin/bash

###############################################################################
# FULL REFRESH SCRIPT FOR PUBINFO (macOS)
# Drops the database, recreates it, loads schema + data, and cleans up files.
###############################################################################

cd "$(dirname "$0")"
clear

echo "=== PUBINFO FULL REFRESH ==="
echo

# --- 1. Get MySQL root password ---
if [ -n "$1" ]; then
    pwd="$1"
else
    read -s -p "Enter your MySQL root password: " pwd
    echo
fi

echo
echo "Dropping and recreating database 'capublic'..."
mysql -h localhost -u root -p"$pwd" -e "DROP DATABASE IF EXISTS capublic; CREATE DATABASE capublic;"

if [ $? -ne 0 ]; then
    echo "Error: Failed to drop/create database. Stopping."
    exit 1
fi

echo "Database recreated successfully."
echo

# --- 2. Load schema ---
echo "Loading schema from capublic.sql..."
mysql -h localhost -u root -p"$pwd" capublic < capublic.sql

if [ $? -ne 0 ]; then
    echo "Error: Failed to load schema. Stopping."
    exit 1
fi

echo "Schema loaded."
echo

# --- 3. Load all PUBINFO data ---
echo "Loading PUBINFO data using loadData.sh..."
./loadData.sh "$pwd"

if [ $? -ne 0 ]; then
    echo "Error: loadData.sh failed. Stopping."
    exit 1
fi

echo "Data load completed."
echo

# --- 4. Cleanup .dat and .txt ---
echo "Cleaning up import files using cleanup.sh..."
./cleanup.sh

echo "Cleanup complete."
echo

# --- 5. Basic verification ---
echo "Verifying row counts..."
mysql -h localhost -u root -p"$pwd" capublic <<EOF
SELECT 'bill_tbl', COUNT(*) FROM bill_tbl;
SELECT 'bill_version_tbl', COUNT(*) FROM bill_version_tbl;
SELECT 'bill_history_tbl', COUNT(*) FROM bill_history_tbl;
SELECT 'law_section_tbl', COUNT(*) FROM law_section_tbl;
SELECT 'codes_tbl', COUNT(*) FROM codes_tbl;
EOF

echo
echo "=== FULL REFRESH COMPLETE ==="
echo "capublic is now up-to-date and fully rebuilt."
echo