#!/bin/bash

###############################################################################
# SMART-UPDATE.SH
#
# Automatically updates PUBINFO only when the upstream ZIP file changes.
# Steps:
#   1. Check Last-Modified of upstream ZIP
#   2. Skip download if identical to stored timestamp
#   3. Download ZIP if changed
#   4. Unzip into ./pubinfo
#   5. Run full refresh
#   6. Compute MD5 of law_section_tbl and detect Code changes
#   7. Run verify scripts
#   8. Save metadata to pubinfo-<year>.meta
#
###############################################################################

cd "$(dirname "$0")"
clear

echo "=== SMART PUBINFO UPDATE ==="
echo

# --- 1. Accept year arg or ask ---
if [ -z "$1" ]; then
    read -p "Enter session year to update (e.g. 2025): " YEAR
else
    YEAR="$1"
fi

ZIP_URL="https://downloads.leginfo.legislature.ca.gov/pubinfo_${YEAR}.zip"
META_FILE="pubinfo-${YEAR}.meta"

echo "Checking PUBINFO for year: ${YEAR}"
echo "URL: ${ZIP_URL}"
echo

# --- 2. Fetch remote Last-Modified ---
REMOTE_TIME=$(curl -sI "$ZIP_URL" | grep -i "Last-Modified:" | cut -d' ' -f2-)
if [ -z "$REMOTE_TIME" ]; then
    echo "ERROR: Could not retrieve Last-Modified header."
    exit 1
fi

echo "Remote Last-Modified: $REMOTE_TIME"

# --- 3. Load previous Last-Modified from metadata file ---
if [ -f "$META_FILE" ]; then
    LOCAL_TIME=$(grep "^Last-Modified:" "$META_FILE" | cut -d' ' -f2-)
    echo "Local Last-Modified:  $LOCAL_TIME"
else
    LOCAL_TIME="(none)"
    echo "Local Last-Modified:  (none)"
fi

# --- 4. Compare timestamps ---
if [ "$REMOTE_TIME" = "$LOCAL_TIME" ]; then
    echo
    echo "✔ No update needed. Remote timestamp matches local."
    echo "✔ ZIP did not change. Exiting."
    echo
    exit 0
fi

echo
echo "🔄 Update detected! Downloading updated ZIP..."
echo

# --- 5. Download the ZIP ---
ZIP_FILE="pubinfo_${YEAR}.zip"
curl -L -o "$ZIP_FILE" "$ZIP_URL"

if [ $? -ne 0 ]; then
    echo "ERROR: Download failed."
    exit 1
fi

echo "✔ Download complete: $ZIP_FILE"
echo

# --- 6. Unzip into ./pubinfo ---
echo "Extracting ZIP into ./pubinfo..."
unzip -o "$ZIP_FILE" -d ./pubinfo > /dev/null
echo "✔ Extracted."
echo

# --- 7. Ask for MySQL password if not passed as arg ---
if [ -z "$2" ]; then
    read -s -p "Enter your MySQL root password: " DBPASS
    echo
else
    DBPASS="$2"
fi

# --- 8. Run full refresh ---
echo
echo "=== Running full-refresh.sh ==="
./full-refresh.sh "$DBPASS"

echo
echo "=== Running verify-refresh.sh ==="
./verify-refresh.sh "$DBPASS"

echo
echo "=== Running verify-refresh-diff.sh ==="
./verify-refresh-diff.sh

# --- 9. Compute MD5 of Code text ---
echo
echo "Computing Code MD5 fingerprint..."

CODE_MD5=$(mysql -h localhost -u root -p"$DBPASS" -Nse \
    "SELECT MD5(GROUP_CONCAT(section_text ORDER BY section_id SEPARATOR '||')) FROM capublic.law_section_tbl;")

echo "New Code MD5: $CODE_MD5"
echo

# --- 10. Load previous Code MD5 if exists ---
if [ -f "$META_FILE" ]; then
    OLD_MD5=$(grep "^CodeMD5:" "$META_FILE" | cut -d' ' -f2-)
else
    OLD_MD5=""
fi

# --- 11. Write metadata file ---
echo "Last-Modified: $REMOTE_TIME" > "$META_FILE"
echo "CodeMD5: $CODE_MD5" >> "$META_FILE"

# --- 12. Determine nature of update ---
echo
if [ "$OLD_MD5" = "$CODE_MD5" ]; then
    echo "✔ Code text unchanged (only bills/committees updated)."
else
    echo "🔔 CODE UPDATED! Statutory text changed."
fi

echo
echo "Metadata saved to: $META_FILE"
echo
echo "=== SMART UPDATE COMPLETE ==="
echo
