#!/usr/bin/env python3
"""Fail CI if any SQL file has a syntax error (pglast = the real PostgreSQL parser).

Usage: python3 scripts/check-sql.py
Checks: supabase/migrations/*.sql, demo/*.sql, supabase-new-migrations.sql

NOTE — honest limit: this is syntax-only. It does NOT catch semantic errors
such as the old 022 backfill bug (invalid FROM-clause reference, error 42P10),
which PostgreSQL only reports when the statement is planned against a real
database. Catching that class needs a live PostgreSQL (e.g. a CI service
container that actually runs the migrations). This check still catches syntax
errors, unbalanced statements and truncated files before they reach Supabase.
"""

import glob
import sys

try:
    import pglast
except ImportError:
    print("pglast is not installed; run: pip install pglast", file=sys.stderr)
    sys.exit(2)

files = sorted(
    set(
        glob.glob("supabase/migrations/*.sql")
        + glob.glob("demo/*.sql")
        + ["supabase-new-migrations.sql"]
    )
)
if not files:
    print("no SQL files found", file=sys.stderr)
    sys.exit(2)

failed = 0
for path in files:
    sql = open(path, encoding="utf-8").read()
    try:
        stmts = pglast.parse_sql(sql)
        print(f"OK   {path} ({len(stmts)} statements)")
    except Exception as exc:  # pglast.Error
        failed += 1
        print(f"FAIL {path}: {exc}", file=sys.stderr)

print(f"{len(files) - failed}/{len(files)} SQL files parsed OK")
sys.exit(1 if failed else 0)
