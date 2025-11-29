#!/bin/zsh
set -e

echo "=== PUBINFO DATA LOAD ==="

# Prompt once for MySQL root password
read -s "pwd?Enter MySQL root password: "
echo ""
export MYSQL_PWD="$pwd"

DB="capublic"

# Case-insensitive matching for .dat files
setopt nocaseglob

# Array to store summary lines
summary=()

for t in $(cat tables_lc.lst); do
  # Find matching .dat (any case)
  matches=(${t}.dat(N))
  if (( ${#matches} == 0 )); then
    summary+="$t : NO DATA FILE FOUND"
    continue
  fi

  datfile=$matches[1]

  echo "Loading $t ..."

  # Load schema
  mysql -uroot "$DB" -v -v -f < "${t}.sql" >/dev/null 2>&1

  # Load data
  mysql -uroot --local-infile=1 "$DB" -e "
    LOAD DATA LOCAL INFILE '${datfile}'
    INTO TABLE ${t}
    FIELDS TERMINATED BY '|'
    LINES TERMINATED BY '\n';
  " >/dev/null 2>&1

  # Count rows
  rowcount=$(mysql -N -uroot "$DB" -e "SELECT COUNT(*) FROM ${t};")

  # Store in summary
  summary+="$t : ${rowcount} rows"
done

echo ""
echo "=== PUBINFO DATA LOAD COMPLETE ==="
echo ""
echo "=== SUMMARY REPORT ==="
for line in $summary; do
  echo $line
done
echo "======================="
