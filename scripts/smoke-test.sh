#!/usr/bin/env bash
# Portfolio maintenance: smoke test the original SQL in an isolated disposable database.
set -euo pipefail
cd "$(dirname "$0")/.."
container="workload-smoke-$$-$RANDOM"
trap 'docker rm -f "$container" >/dev/null 2>&1 || true' EXIT
docker run --rm -d --name "$container" -e POSTGRES_PASSWORD=local-smoke-only -e POSTGRES_DB=workload postgres:16 >/dev/null
for attempt in $(seq 1 60); do
  if docker exec "$container" pg_isready -U postgres -d workload >/dev/null 2>&1; then break; fi
  sleep 1
done
# No database port is published. All SQL runs inside this temporary container.
run_sql() {
  docker exec -i "$container" psql -X -U postgres -d workload -v ON_ERROR_STOP=1 "$@"
}
run_sql < Task2/create_database.sql
run_sql < Task2/insert_data_2.sql
run_sql <<'SQL'
DO $$
BEGIN
  IF (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE') <> 14 THEN
    RAISE EXCEPTION 'Expected 14 base tables';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM constants WHERE name='max_instances_per_period' AND value=4) THEN
    RAISE EXCEPTION 'Missing allocation limit';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM employee_activity_allocation) THEN
    RAISE EXCEPTION 'No teaching allocations loaded';
  END IF;
  BEGIN
    INSERT INTO constants(name,value) VALUES ('smoke_negative_test',-1);
    RAISE EXCEPTION 'Negative constant was incorrectly accepted';
  EXCEPTION WHEN check_violation THEN
    NULL;
  END;
END $$;
SQL
for query in Task2/query{1,2,3,4}.sql; do
  echo "Running $query"
  # Suppress report rows in logs; execution errors still fail the test.
  run_sql < "$query" >/dev/null
done
echo "Schema, seed data, check constraint and four analytical queries passed."
