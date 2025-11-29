#!/bin/bash

clear

# Ask for password unless provided as $1
if [ -z "$1" ]; then
    read -s -p "Please enter your MySQL root password: " pwd
    echo
else
    pwd="$1"
fi

cd "$(dirname "$0")"

echo "Creating capublic database..."
mysql -h localhost -u root -p"$pwd" < capublic.sql

echo "Done creating capublic."
