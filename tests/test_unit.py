"""Tests that need no database: script splitting, migration discovery, report formatting."""
import pytest

from erplab import runner


def test_split_on_go_lines_only():
    sql = "CREATE TABLE t (GOAL INT)\nGO\nSELECT 'GO' AS x\n  go ;\nSELECT 1"
    assert runner.split_batches(sql) == ["CREATE TABLE t (GOAL INT)", "SELECT 'GO' AS x", "SELECT 1"]


def test_migrations_are_consecutive_and_named():
    ms = runner.discover_migrations()
    assert [m.version for m in ms] == list(range(1, len(ms) + 1))
    assert all(len(m.checksum) == 16 for m in ms)


def test_bad_migration_name_rejected(tmp_path):
    (tmp_path / "001_init.sql").write_text("SELECT 1")
    with pytest.raises(ValueError):
        runner.discover_migrations(tmp_path)


def test_gap_in_versions_rejected(tmp_path):
    (tmp_path / "V001__a.sql").write_text("SELECT 1")
    (tmp_path / "V003__c.sql").write_text("SELECT 1")
    with pytest.raises(ValueError):
        runner.discover_migrations(tmp_path)


def test_report_flags_incomplete_upgrade():
    rep = runner.health_report({"hc_x": [], "hc_y": [{"issue": "a", "detail": "b"}]}, {1: "x"})
    assert "UPGRADE INCOMPLETE" in rep and "1 finding(s)" in rep and "| a | b |" in rep
