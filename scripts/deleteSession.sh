#!/bin/bash

cd "$(dirname "$0")"

clear

# Ask for the session year
read -p "Please enter session year to delete: " sey

# Confirm before proceeding
read -p "Are you sure you want to delete ALL records for session year $sey? [y/n]: " ans
if [ "$ans" != "y" ]; then
    echo "Aborted."
    exit 0
fi

# Ask for MySQL root password
read -s -p "Please enter your MySQL root password: " pwd
echo

# Build deleteSession.sql exactly like the .bat file
{
    echo "\T deleteSession.log"
    echo "use \`capublic\`;"
    echo "Delete From capublic.bill_analysis_tbl         Where bill_id like '%$sey%';"
    echo "Delete From capublic.bill_detail_vote_tbl      Where bill_id like '%$sey%';"
    echo "Delete From capublic.bill_history_tbl          Where bill_id like '%$sey%';"
    echo "Delete From capublic.bill_summary_vote_tbl     Where bill_id like '%$sey%';"
    echo "Delete From capublic.bill_tbl                  Where bill_id like '%$sey%';"
    echo "Delete From capublic.bill_version_authors_tbl  Where bill_version_id like '%$sey%';"
    echo "Delete From capublic.bill_version_tbl          Where bill_version_id like '%$sey%';"
    echo "Delete From capublic.committee_hearing_tbl     Where bill_id like '%$sey%';"
    echo "Delete From capublic.daily_file_tbl            Where bill_id like '%$sey%';"
    echo "Delete From capublic.legislator_tbl            Where session_year like '%$sey%';"
    echo "Delete From capublic.location_code_tbl         Where session_year like '%$sey%';"
    echo "Delete From capublic.veto_message_tbl          Where bill_id like '%$sey%';"
    echo "Commit;"
    echo "Quit"
} > deleteSession.sql

# Run deletion
mysql -h localhost -u root -p"$pwd" -D capublic -v -v -f < deleteSession.sql > deleteSession.log 2>&1

# Display the log
cat deleteSession.log

echo "done."
