#!/bin/zsh
set -euo pipefail

echo "=============================================="
echo "   PUBINFO LOB LOADER — FIXED DELUXE EDITION"
echo "=============================================="

# Prompt once
read -s "pwd?Enter MySQL root password: "
echo ""
export MYSQL_PWD="$pwd"

DB="capublic"
DATFILE="LAW_SECTION_TBL.dat"

if [[ ! -f "$DATFILE" ]]; then
  echo "ERROR: $DATFILE not found."
  exit 1
fi

TOTAL_ROWS=$(wc -l < "$DATFILE")
echo "Found $TOTAL_ROWS rows in DAT file."
echo ""

echo "Truncating law_section_tbl..."
mysql -uroot "$DB" -e "TRUNCATE TABLE law_section_tbl;"
echo "✓ Table truncated"
echo ""

START_TIME=$SECONDS
processed=0

# strip backticks + NULL helper
clean() {
    local v="$1"
    v="${v#\`}"
    v="${v%\`}"
    [[ "$v" == "NULL" ]] && echo "" || echo "$v"
}

print_status() {
    local now=$SECONDS
    local elapsed=$((now - START_TIME))
    local rate=$(( processed / (elapsed > 0 ? elapsed : 1) ))
    printf "Progress: %d / %d rows (%d/sec)\r" "$processed" "$TOTAL_ROWS" "$rate"
}

echo "Starting LOB load..."
echo ""

# read DAT rows STREAMING
while IFS=$'\t' read -r f1 f2 f3 f4 f5 f6 f7 f8 f9 f10 f11 f12 f13 f14 f15 f16 f17 f18
do
    ((processed++))

    id=$(clean "$f1")
    law_code=$(clean "$f2")
    section_num=$(clean "$f3")
    op_statues=$(clean "$f4")
    op_chapter=$(clean "$f5")
    op_section=$(clean "$f6")
    effective_date=$(clean "$f7")
    law_section_version_id=$(clean "$f8")
    division=$(clean "$f9")
    title=$(clean "$f10")
    part=$(clean "$f11")
    chapter=$(clean "$f12")
    article=$(clean "$f13")
    history=$(clean "$f14")
    lobfile=$(clean "$f15")
    active_flg=$(clean "$f16")
    trans_uid=$(clean "$f17")
    trans_update=$(clean "$f18")

    # load LOB content
    xml=""
    if [[ -f "$lobfile" ]]; then
        xml=$(<"$lobfile")
        xml=${xml//\'/\'\'}     # escape quotes
        xml=${xml//\\/\\\\}    # escape backslashes
    fi

    # INSERT row
    mysql -uroot "$DB" -e "
      INSERT INTO law_section_tbl (
        id, law_code, section_num, op_statues, op_chapter, op_section,
        effective_date, law_section_version_id, division, title, part,
        chapter, article, history, content_xml, active_flg, trans_uid, trans_update
      ) VALUES (
        '$id', '$law_code', '$section_num', '$op_statues', '$op_chapter', '$op_section',
        '$effective_date', '$law_section_version_id', '$division', '$title', '$part',
        '$chapter', '$article', '$history', '$xml', '$active_flg', '$trans_uid', '$trans_update'
      );
    " || {
        echo ""
        echo "ERROR inserting row #$processed"
        echo "ID: $id"
        exit 1
    }

    # update every 250 rows
    if (( processed % 250 == 0 )); then
        print_status
    fi

done < "$DATFILE"

echo ""
echo "=============================================="
echo " LOB LOAD COMPLETE"
echo " Processed rows: $processed"
echo " Time: $((SECONDS - START_TIME)) seconds"
echo "=============================================="

