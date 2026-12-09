# Construction ERP Support Lab (SQL Server)

![sqlserver-tests](https://github.com/StephenRajva/construction-erp-support-lab/actions/workflows/ci.yml/badge.svg)

A hands-on lab for the day-to-day work of an **ERP technical support / TechOps engineer**: upgrading a customer database safely, diagnosing problems with read-only SQL Server health checks, writing knowledge-base articles and escalating to hosting partners and development in a structured way.

It runs against a **real SQL Server 2022** instance (the official container in GitHub Actions) using a small, fictional construction-ERP schema: companies, jobs and cost codes (phases), vendors and AP invoices, crew timecards and job cost detail.

**Author:** Stephen Raj V.A. · [LinkedIn](https://linkedin.com/in/stephenrajva)

> The schema and data are a simplified, fictional model built for practice. It is not Viewpoint, Trimble or any vendor's product.

---

## What is in it

| Area | Files | What it shows |
|---|---|---|
| **Upgrades / migrations** | `sql/migrations/V001..V003`, `src/erplab/runner.py` | Versioned scripts applied in order, each in its own transaction and recorded in `dbo.SchemaVersion` with a checksum. Re-running is safe (applied versions are skipped); a script edited after release is refused. V003 is a "2026 R2" upgrade: new column, new table, reporting index and view, all with re-run guards. |
| **Health checks** | `sql/healthchecks/hc_01..hc_07` | Blocking sessions, long-running requests, index fragmentation, missing-index suggestions, data/log space, application data integrity (AP lines to non-existent cost codes, header ≠ lines, cost on closed jobs, duplicate vendor invoices) and orphaned users after a restore. Output: a markdown health report. |
| **Knowledge base** | `kb/KB-001..006` | Posting hangs (blocking), upgrade stopped part-way, login failed 18456 after restore, log full 9002, slow job-cost report after upgrade, cannot connect (DNS / port 1433 / firewall / named instance). Each: symptoms, cause, read-only diagnosis, resolution, verification. |
| **Process** | `docs/upgrade-runbook.md`, `docs/escalation-workflow.md`, `docs/ticket-template.md` | Pre-checks, COPY_ONLY backup + verify, apply, verify, rollback; L1/L2/hosting-partner/development escalation with what evidence to attach. |
| **Tests** | `tests/` | 5 unit tests + 8 integration tests on SQL Server, including one that **creates real blocking** between two sessions and checks the health check reports it with an `LCK_` wait. |

## Run it

With Docker:
```bash
docker run -e ACCEPT_EULA=Y -e MSSQL_SA_PASSWORD='Lab_Passw0rd!2026' -p 1433:1433 -d mcr.microsoft.com/mssql/server:2022-latest
pip install -r requirements.txt
export MSSQL_PASSWORD='Lab_Passw0rd!2026' PYTHONPATH=src

python -m erplab.runner migrate        # creates ConstructERP, applies V001-V003
python -m erplab.runner status         # applied / pending / checksum drift
python -m erplab.runner health --out reports/health_report.md
pytest -q
```
To see the integrity check find problems, run `sql/support/seed_known_issues.sql` (in SSMS, Azure Data Studio or `sqlcmd`) and run `health` again.

The same scripts work against Azure SQL Managed Instance or a hosted SQL Server; point `MSSQL_HOST` at it.

## Example (after seeding known issues)

```
| Check                  | Result          |
| hc_01_blocking         | OK              |
| hc_06_data_integrity   | 4 finding(s)    |
...
AP line points to a job phase that does not exist | InvoiceId=4 Line=2 Job=2 Phase=99-999
AP invoice header does not equal sum of lines     | InvoiceId=4 header=50000.00 lines=45000.00
Cost posted to a closed job                       | CostId=4 Job=23-090 Amount=1920.00
Duplicate vendor invoice number                   | Vendor=1 VendorInvNo=RMX-4471 count=2
```

## Design choices
- **Read-only first.** Every health check is a `SELECT`; changes (KILL, data fixes, index changes) are in KB articles as steps that need customer approval.
- **One transaction per version** so a failed upgrade never leaves a half-applied version.
- **Checksums on applied scripts** so "someone edited the upgrade script" is caught before it causes drift.

## License
MIT
