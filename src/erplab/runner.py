"""Apply versioned upgrade scripts and run health checks against SQL Server.

  python -m erplab.runner migrate        apply pending migrations (records each in dbo.SchemaVersion)
  python -m erplab.runner status         show applied / pending versions and checksum drift
  python -m erplab.runner health [--out reports/health_report.md]

Connection settings come from environment variables:
  MSSQL_HOST (localhost) MSSQL_PORT (1433) MSSQL_USER (sa) MSSQL_PASSWORD MSSQL_DB (ConstructERP)
"""
from __future__ import annotations

import argparse
import hashlib
import os
import re
import sys
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MIGRATIONS = ROOT / "sql" / "migrations"
HEALTHCHECKS = ROOT / "sql" / "healthchecks"
GO_RE = re.compile(r"^\s*GO\s*;?\s*$", re.IGNORECASE | re.MULTILINE)
VERSION_RE = re.compile(r"^V(\d{3})__(.+)\.sql$")


def split_batches(sql: str) -> list[str]:
    """Split a script on GO separator lines (GO is a client command, not T-SQL)."""
    return [b.strip() for b in GO_RE.split(sql) if b.strip()]


@dataclass
class Migration:
    version: int
    description: str
    path: Path

    @property
    def checksum(self) -> str:
        return hashlib.sha256(self.path.read_bytes()).hexdigest()[:16]


def discover_migrations(folder: Path = MIGRATIONS) -> list[Migration]:
    found = []
    for p in sorted(folder.glob("*.sql")):
        m = VERSION_RE.match(p.name)
        if not m:
            raise ValueError(f"Migration file name must look like V001__description.sql: {p.name}")
        found.append(Migration(int(m.group(1)), m.group(2).replace("_", " "), p))
    versions = [m.version for m in found]
    if versions != list(range(1, len(versions) + 1)):
        raise ValueError(f"Migration versions must be consecutive from 1, got {versions}")
    return found


def connect(database: str | None = None, autocommit: bool = False):
    import pymssql  # imported lazily so unit tests run without a server
    conn = pymssql.connect(server=os.environ.get("MSSQL_HOST", "localhost"),
                           port=int(os.environ.get("MSSQL_PORT", "1433")),
                           user=os.environ.get("MSSQL_USER", "sa"),
                           password=os.environ["MSSQL_PASSWORD"],
                           database=database or os.environ.get("MSSQL_DB", "ConstructERP"),
                           login_timeout=10)
    conn.autocommit(autocommit)
    return conn


def ensure_database() -> None:
    db = os.environ.get("MSSQL_DB", "ConstructERP")
    if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]{0,63}", db):
        raise ValueError("MSSQL_DB must be a simple identifier")
    with connect("master", autocommit=True) as conn:
        cur = conn.cursor()
        cur.execute(f"IF DB_ID('{db}') IS NULL CREATE DATABASE [{db}]")


SCHEMA_VERSION_DDL = """
IF OBJECT_ID('dbo.SchemaVersion', 'U') IS NULL
CREATE TABLE dbo.SchemaVersion (
    Version     INT          NOT NULL PRIMARY KEY,
    Description NVARCHAR(200) NOT NULL,
    Checksum    CHAR(16)     NOT NULL,
    AppliedAt   DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
    AppliedBy   NVARCHAR(128) NOT NULL DEFAULT SUSER_SNAME()
)"""


def applied_versions(conn) -> dict[int, str]:
    cur = conn.cursor()
    cur.execute(SCHEMA_VERSION_DDL)
    conn.commit()
    cur.execute("SELECT Version, Checksum FROM dbo.SchemaVersion")
    return {int(v): c for v, c in cur.fetchall()}


def migrate(conn, migrations: list[Migration] | None = None) -> list[int]:
    """Apply pending migrations, each in its own transaction. Refuse to continue if an applied script was edited."""
    migrations = migrations or discover_migrations()
    done = applied_versions(conn)
    for m in migrations:
        if m.version in done and done[m.version] != m.checksum:
            raise RuntimeError(f"V{m.version:03d} was changed after it was applied "
                               f"(db {done[m.version]} vs file {m.checksum}); write a new migration instead")
    applied = []
    for m in migrations:
        if m.version in done:
            continue
        cur = conn.cursor()
        try:
            for batch in split_batches(m.path.read_text(encoding="utf-8")):
                cur.execute(batch)
            cur.execute("INSERT INTO dbo.SchemaVersion (Version, Description, Checksum) VALUES (%d, %s, %s)",
                        (m.version, m.description, m.checksum))
            conn.commit()
            applied.append(m.version)
        except Exception:
            conn.rollback()
            raise
    return applied


def run_script(conn, path: Path) -> list[dict]:
    cur = conn.cursor(as_dict=True)
    rows: list[dict] = []
    for batch in split_batches(path.read_text(encoding="utf-8")):
        cur.execute(batch)
        if cur.description:
            rows.extend(cur.fetchall())
    conn.commit()
    return rows


def health(conn, folder: Path = HEALTHCHECKS) -> dict[str, list[dict]]:
    return {p.stem: run_script(conn, p) for p in sorted(folder.glob("hc_*.sql"))}


def health_report(results: dict[str, list[dict]], versions: dict[int, str]) -> str:
    when = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    expected = len(discover_migrations())
    lines = [f"# SQL Server health report - {when}", "",
             f"Schema version: **V{max(versions) if versions else 0:03d}** (expected V{expected:03d})"
             + ("" if versions and max(versions) == expected else " - **UPGRADE INCOMPLETE**"), "",
             "| Check | Result |", "|---|---|"]
    for name, rows in results.items():
        lines.append(f"| {name} | {'OK' if not rows else f'**{len(rows)} finding(s)**'} |")
    for name, rows in results.items():
        if rows:
            lines += ["", f"## {name}", "", "| " + " | ".join(rows[0]) + " |", "|" + "---|" * len(rows[0])]
            lines += ["| " + " | ".join(str(v) for v in r.values()) + " |" for r in rows]
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["migrate", "status", "health"])
    ap.add_argument("--out", type=Path)
    a = ap.parse_args(argv)
    if a.command == "migrate":
        ensure_database()
    with connect() as conn:
        if a.command == "migrate":
            applied = migrate(conn)
            print(f"Applied: {['V%03d' % v for v in applied] or 'nothing (already up to date)'}")
        elif a.command == "status":
            done = applied_versions(conn)
            for m in discover_migrations():
                state = "applied" if m.version in done else "PENDING"
                drift = " (CHECKSUM DRIFT)" if m.version in done and done[m.version] != m.checksum else ""
                print(f"V{m.version:03d} {m.description:<30} {state}{drift}")
        else:
            report = health_report(health(conn), applied_versions(conn))
            if a.out:
                a.out.parent.mkdir(parents=True, exist_ok=True)
                a.out.write_text(report, encoding="utf-8")
            print(report)
    return 0


if __name__ == "__main__":
    sys.exit(main())
