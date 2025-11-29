#!/bin/zsh

echo "=== PUBINFO FILE SANITIZER ==="

# Ensure dos2unix exists
if ! command -v dos2unix >/dev/null 2>&1; then
    echo "ERROR: dos2unix not installed. Install with: brew install dos2unix"
    exit 1
fi

echo ""
echo "Scanning for .dat and .lob files (streaming)..."
echo ""

total=0
converted=0
skipped=0

# Streaming loop (works with 180k+ files)
find . -maxdepth 1 -type f \( -name "*.dat" -o -name "*.lob" \) |
while read -r f; do
    ((total++))

    if file "$f" | grep -q "CRLF"; then
        echo "Converting CRLF → LF: $f"
        dos2unix "$f" >/dev/null
        ((converted++))
    else
        ((skipped++))
    fi

    (( total % 2000 == 0 )) && echo "  Processed $total files..."
done

echo ""
echo "=== SANITIZE SUMMARY ==="
echo "Total files scanned:   $total"
echo "Converted by dos2unix: $converted"
echo "Already clean:         $skipped"
echo ""
echo "Sanitization complete."

