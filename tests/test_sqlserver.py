"""Integration tests against a real SQL Server (run in CI with the official SQL Server 2022 container).
Skipped locally when MSSQL_PASSWORD is not set."""
import os
import threading
import time
from pathlib import Path

import pytest

from erplab import runner

pytestmark = pytest.mark.skipif(not os.environ.get("MSSQL_PASSWORD"), reason="needs SQL Server")
ROOT = Path(__file__).resolve().parents[1]


@pytest.fixture(scope="module")
def conn():
    runner.ensure_database()
    c = runner.connect()
    runner.migrate(c)
    yield c
    c.close()


def test_upgrade_applies_all_versions_and_is_idempotent(conn):
    assert sorted(runner.applied_versions(conn)) == [m.version for m in runner.discover_migrations()]
    assert runner.migrate(conn) == []  # second run does nothing


def test_r2_upgrade_objects_exist(conn):
    cur = conn.cursor()
    cur.execute("SELECT COL_LENGTH('dbo.APInvoice','RetainagePct'), OBJECT_ID('dbo.JobChangeOrder'), "
                "OBJECT_ID('dbo.vw_JobCostSummary')")
    assert all(v is not None for v in cur.fetchone())


def test_job_cost_view(conn):
    cur = conn.cursor(as_dict=True)
    cur.execute("SELECT ActualCost, RemainingBudget, BudgetAmount FROM dbo.vw_JobCostSummary "
                "WHERE JobCode = '24-101' AND PhaseCode = '03-300'")
    r = cur.fetchone()
    assert float(r["ActualCost"]) == 412000.0
    assert float(r["RemainingBudget"]) == float(r["BudgetAmount"]) - 412000.0


def test_edited_migration_is_detected(conn, tmp_path):
    for m in runner.discover_migrations():
        (tmp_path / m.path.name).write_text(m.path.read_text())
    (tmp_path / "V001__base_schema.sql").write_text("-- edited after release\n")
    with pytest.raises(RuntimeError, match="changed after it was applied"):
        runner.migrate(conn, runner.discover_migrations(tmp_path))


def test_clean_data_passes_integrity_check(conn):
    rows = runner.run_script(conn, ROOT / "sql/healthchecks/hc_06_data_integrity.sql")
    assert rows == []


def test_integrity_check_finds_seeded_issues(conn):
    runner.run_script(conn, ROOT / "sql/support/seed_known_issues.sql")
    issues = {r["issue"] for r in runner.run_script(conn, ROOT / "sql/healthchecks/hc_06_data_integrity.sql")}
    assert issues == {"AP line points to a job phase that does not exist",
                      "AP invoice header does not equal sum of lines",
                      "Cost posted to a closed job",
                      "Duplicate vendor invoice number"}


def test_blocking_is_detected(conn):
    """Session A holds an uncommitted update; session B waits on the same row; the health check must see it."""
    a = runner.connect()
    b = runner.connect()
    try:
        ca = a.cursor()
        ca.execute("UPDATE dbo.Job SET ContractAmount = ContractAmount + 1 WHERE JobCode = '24-101'")  # open tran
        t = threading.Thread(target=lambda: _blocked_update(b), daemon=True)
        t.start()
        found = []
        for _ in range(20):
            time.sleep(0.5)
            found = runner.run_script(conn, ROOT / "sql/healthchecks/hc_01_blocking.sql")
            if found:
                break
        assert found, "blocking session was not reported"
        assert found[0]["wait_type"].startswith("LCK_")
    finally:
        a.rollback()
        a.close()
        t.join(timeout=10)
        b.close()


def _blocked_update(conn):
    cur = conn.cursor()
    cur.execute("SET LOCK_TIMEOUT 8000")
    try:
        cur.execute("UPDATE dbo.Job SET ContractAmount = ContractAmount + 1 WHERE JobCode = '24-101'")
    except Exception:
        pass
    conn.rollback()


def test_full_health_report(conn, tmp_path):
    out = tmp_path / "report.md"
    assert runner.main(["health", "--out", str(out)]) == 0
    text = out.read_text()
    assert "hc_06_data_integrity" in text and "Schema version: **V003**" in text
