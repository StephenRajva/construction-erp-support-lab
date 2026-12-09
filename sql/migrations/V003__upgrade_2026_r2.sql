-- V003: "2026 R2" product upgrade - the kind of schema change an ERP upgrade ships with.
-- Written to be safe to re-run (guards on every object) because upgrades are sometimes resumed after a failure.

IF COL_LENGTH('dbo.APInvoice', 'RetainagePct') IS NULL
    ALTER TABLE dbo.APInvoice ADD RetainagePct DECIMAL(5,2) NOT NULL
        CONSTRAINT DF_APInvoice_Retainage DEFAULT (0);
GO

IF OBJECT_ID('dbo.JobChangeOrder', 'U') IS NULL
    CREATE TABLE dbo.JobChangeOrder (
        ChangeOrderId INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
        JobId         INT           NOT NULL REFERENCES dbo.Job(JobId),
        CONo          VARCHAR(10)   NOT NULL,
        Description   NVARCHAR(200) NOT NULL,
        Amount        DECIMAL(14,2) NOT NULL,
        Approved      BIT           NOT NULL DEFAULT 0
    );
GO

-- Reporting index added in R2 (job cost inquiry was slow on large jobs)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_JobCostDetail_Job_Phase'
               AND object_id = OBJECT_ID('dbo.JobCostDetail'))
    CREATE NONCLUSTERED INDEX IX_JobCostDetail_Job_Phase
        ON dbo.JobCostDetail (JobId, PhaseCode) INCLUDE (Amount, PostedDate);
GO

CREATE OR ALTER VIEW dbo.vw_JobCostSummary AS
SELECT  j.JobCode, j.JobName, p.PhaseCode, p.PhaseName, p.BudgetAmount,
        ISNULL(SUM(c.Amount), 0)                  AS ActualCost,
        p.BudgetAmount - ISNULL(SUM(c.Amount), 0) AS RemainingBudget
FROM dbo.Job j
JOIN dbo.JobPhase p ON p.JobId = j.JobId
LEFT JOIN dbo.JobCostDetail c ON c.JobId = p.JobId AND c.PhaseCode = p.PhaseCode
GROUP BY j.JobCode, j.JobName, p.PhaseCode, p.PhaseName, p.BudgetAmount;
GO
