#!/bin/bash

# Secure password input
if [ -z "$1" ]; then
    read -s -p "Enter MySQL root password: " pwd
    echo
else
    pwd="$1"
fi

cd "$(dirname "$0")"

echo "Truncating all capublic tables..."

# Run the official TRUNCATE script
mysql -h localhost -u root -p"$pwd" capublic < truncateAll.sql

echo "All tables truncated."
