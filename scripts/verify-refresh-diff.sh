#!/bin/bash

###############################################################################
# VERIFY-REFRESH-DIFF.SH
# Compares the most recent verify report with the previous one.
#
# Produces:
#  - A colorized terminal diff
#  - A timestamped snapshot of the current report
#  - A diff CSV comparing old/new row counts + statuses
#
# Requires:
#   - verify-refresh.sh (deluxe version)
#   - verify-report.csv (created by running verify-refresh.sh)
#
###############################################################################

cd "$(dirname "$0")"
clear

echo "=== PUBINFO REFRESH DIFF CHECK ==="
echo

# Colors
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

# Ensure verify-report.csv exists
if [ ! -f verify-report.csv ]; then
    echo -e "${RED}Error:${NC} No verify-report.csv found."
    echo "Run ./verify-refresh.sh first."
    exit 1
fi

# Create history folder if not exists
mkdir -p verify-history

# Timestamped filename
TS=$(date +"%Y-%m-%d_%H-%M-%S")
CURRENT="verify-report.csv"
SNAPSHOT="verify-history/verify-report-${TS}.csv"

# Copy snapshot
cp "$CURRENT" "$SNAPSHOT"

echo -e "Saved snapshot: ${CYAN}${SNAPSHOT}${NC}"
echo

# Find previous snapshot
PREVIOUS=$(ls verify-history/verify-report-*.csv | sort | tail -2 | head -1)

if [ "$PREVIOUS" = "$SNAPSHOT" ]; then
    echo -e "${YELLOW}No previous snapshot exists to diff against.${NC}"
    echo "This is the first diff snapshot."
    exit 0
fi

echo -e "Comparing with previous snapshot:"
echo -e "  ${CYAN}$PREVIOUS${NC}"
echo

# Prepare diff CSV
DIFF_CSV="verify-diff-${TS}.csv"
echo "table,old_count,new_count,old_status,new_status,change" > "$DIFF_CSV"

# Read headers skipped automatically
tail -n +2 "$PREVIOUS" | while IFS=, read -r table_old old_count old_status; do

    # Look for matching row in current
    line=$(grep "^${table_old}," "$CURRENT")

    if [ -z "$line" ]; then
        echo -e "${RED}Table missing now:${NC} ${table_old}"
        echo "${table_old},${old_count},0,${old_status},missing,missing-now" >> "$DIFF_CSV"
        continue
    fi

    table_new=$(echo "$line" | cut -d',' -f1)
    new_count=$(echo "$line" | cut -d',' -f2)
    new_status=$(echo "$line" | cut -d',' -f3)

    change=$(( new_count - old_count ))
    status_change=""

    # Colorized output logic
    if [ "$old_count" -ne "$new_count" ]; then
        if [ "$change" -gt 0 ]; then
            COLOR=$GREEN
        else
            COLOR=$YELLOW
        fi
        echo -e "${COLOR}${table_old}: count changed ${old_count} → ${new_count}${NC}"
    fi

    if [ "$old_status" != "$new_status" ]; then
        echo -e "${YELLOW}${table_old}: status changed ${old_status} → ${new_status}${NC}"
        status_change="status-change"
    fi

    echo "${table_old},${old_count},${new_count},${old_status},${new_status},${status_change}${change}" >> "$DIFF_CSV"

done

echo
echo "=== DIFF COMPLETE ==="
echo -e "Diff CSV saved to: ${CYAN}${DIFF_CSV}${NC}"
echo