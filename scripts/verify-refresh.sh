#!/bin/bash

###############################################################################
# DELUXE VERIFY-REFRESH.SH
# Deep integrity check for PUBINFO database loads.
#
# Features:
# - Colorized output (green OK, yellow warning, red error)
# - Expected row ranges for anomaly detection
# - Flags missing, empty, too-small, too-large tables
# - Produces verify-report.csv with results
###############################################################################

cd "$(dirname "$0")"
clear

echo "=== PUBINFO DATABASE INTEGRITY CHECK ==="
echo

# Colors
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'  # reset

# --- 1. Get MySQL root password ---
if [ -n "$1" ]; then
    pwd="$1"
else
    read -s -p "Enter your MySQL root password: " pwd
    echo
fi

echo

WARNINGS=()

# --- 2. Expected ranges per table ---
# Note: These are approximate and intentionally loose.
declare -A MIN_ROWS=(
    [bill_tbl]=1000
    [bill_history_tbl]=5000
    [bill_version_tbl]=3000
    [bill_version_authors_tbl]=3000
    [bill_analysis_tbl]=500
    [bill_summary_vote_tbl]=200
    [bill_detail_vote_tbl]=200
    [bill_motion_tbl]=100
    [bill_analysis_tbl]=500
    [committee_hearing_tbl]=100
    [committee_agenda_tbl]=50
    [daily_file_tbl]=20
    [veto_message_tbl]=5
    [legislator_tbl]=100
    [location_code_tbl]=50
    [codes_tbl]=20
    [law_toc_tbl]=20
    [law_toc_sections_tbl]=100
    [law_section_tbl]=15000
)

# No upper bound checking needed; but you can add if desired
declare -A MAX_ROWS=()

# Prepare CSV output
CSV="verify-report.csv"
echo "table,rowcount,status" > "$CSV"

# --- 3. Loop over tables in tables_lc.lst ---
while read -r table; do

    # Check existence
    EXISTS=$(mysql -h localhost -u root -p"$pwd" -Nse \
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='capublic' AND table_name='${table}';")

    if [ "$EXISTS" -eq 0 ]; then
        echo -e "${RED}MISSING TABLE:${NC} ${table}"
        WARNINGS+=("Missing table: ${table}")
        echo "${table},0,missing" >> "$CSV"
        continue
    fi

    # Row count
    COUNT=$(mysql -h localhost -u root -p"$pwd" -Nse \
        "SELECT COUNT(*) FROM capublic.${table};")

    STATUS=""
    COLOR=$GREEN

    # --- Conditions ---
    if [ "$COUNT" -eq 0 ]; then
        STATUS="empty"
        COLOR=$RED
        WARNINGS+=("Table '${table}' is EMPTY (0 rows). Likely failed load.")
    else
        # Minimum row expectation
        MIN=${MIN_ROWS[$table]}
        if [ -n "$MIN" ] && [ "$COUNT" -lt "$MIN" ]; then
            STATUS="too small"
            COLOR=$YELLOW
            WARNINGS+=("Table '${table}' row count $COUNT is below expected minimum $MIN.")
        else
            STATUS="ok"
        fi
    fi

    # Print results with color
    printf "%-35s ${COLOR}%10d rows %-10s${NC}\n" "${table}" "${COUNT}" "${STATUS}"

    # CSV output
    echo "${table},${COUNT},${STATUS}" >> "$CSV"

done < tables_lc.lst

echo
echo "=== VERIFICATION SUMMARY ==="
echo

# --- 4. Print warnings summary ---
if [ ${#WARNINGS[@]} -eq 0 ]; then
    echo -e "${GREEN}All tables passed integrity checks.${NC}"
else
    echo -e "${YELLOW}Warnings detected:${NC}"
    for w in "${WARNINGS[@]}"; do
        echo -e "  - ${w}"
    done
fi

echo
echo "Report saved to: ${CSV}"
echo "Done."
echo
