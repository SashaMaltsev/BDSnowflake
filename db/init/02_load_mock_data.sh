#!/usr/bin/env sh
set -e

echo "Loading CSV files from /data/csv into mock_data..."

for file in /data/csv/MOCK_DATA*.csv; do
  if [ ! -f "$file" ]; then
    continue
  fi
  echo "Importing $file"
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
    -c "\\copy mock_data FROM '$file' WITH (FORMAT csv, HEADER true)"
done

echo "Rows in mock_data:"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -c "SELECT COUNT(*) AS total_rows FROM mock_data;"
