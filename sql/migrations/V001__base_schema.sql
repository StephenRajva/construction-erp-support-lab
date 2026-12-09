-- V001: base schema for a small construction ERP (job cost, accounts payable, payroll time)
-- Modelled loosely on how construction ERPs organise data: company -> job -> phase (cost code).

CREATE TABLE dbo.Company (
    CompanyId     INT           NOT NULL PRIMARY KEY,
    Name          NVARCHAR(100) NOT NULL,
    FiscalYearEnd TINYINT       NOT NULL DEFAULT 3  -- month number
);

CREATE TABLE dbo.Job (
    JobId      INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    CompanyId  INT           NOT NULL REFERENCES dbo.Company(CompanyId),
    JobCode    VARCHAR(20)   NOT NULL,
    JobName    NVARCHAR(120) NOT NULL,
    Status     CHAR(1)       NOT NULL DEFAULT 'O' CHECK (Status IN ('O','C')),  -- Open / Closed
    ContractAmount DECIMAL(14,2) NOT NULL DEFAULT 0,
    CONSTRAINT UQ_Job UNIQUE (CompanyId, JobCode)
);

CREATE TABLE dbo.JobPhase (
    JobId      INT          NOT NULL REFERENCES dbo.Job(JobId),
    PhaseCode  VARCHAR(20)  NOT NULL,
    PhaseName  NVARCHAR(80) NOT NULL,
    BudgetAmount DECIMAL(14,2) NOT NULL DEFAULT 0,
    CONSTRAINT PK_JobPhase PRIMARY KEY (JobId, PhaseCode)
);

CREATE TABLE dbo.Vendor (
    VendorId   INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    CompanyId  INT           NOT NULL REFERENCES dbo.Company(CompanyId),
    VendorName NVARCHAR(120) NOT NULL,
    Active     BIT           NOT NULL DEFAULT 1
);

CREATE TABLE dbo.APInvoice (
    InvoiceId   INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    CompanyId   INT           NOT NULL REFERENCES dbo.Company(CompanyId),
    VendorId    INT           NOT NULL REFERENCES dbo.Vendor(VendorId),
    VendorInvNo VARCHAR(30)   NOT NULL,
    InvoiceDate DATE          NOT NULL,
    Amount      DECIMAL(14,2) NOT NULL,
    Posted      BIT           NOT NULL DEFAULT 0
);

CREATE TABLE dbo.APInvoiceLine (
    InvoiceId  INT           NOT NULL REFERENCES dbo.APInvoice(InvoiceId),
    LineNum     SMALLINT      NOT NULL,
    JobId      INT           NOT NULL,
    PhaseCode  VARCHAR(20)   NOT NULL,
    Amount     DECIMAL(14,2) NOT NULL,
    CONSTRAINT PK_APInvoiceLine PRIMARY KEY (InvoiceId, LineNum)
    -- no FK to JobPhase on purpose: older versions allowed free-typed phases; health check hc_06 finds orphans
);

CREATE TABLE dbo.Employee (
    EmployeeId INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    CompanyId  INT           NOT NULL REFERENCES dbo.Company(CompanyId),
    FullName   NVARCHAR(100) NOT NULL,
    Craft      VARCHAR(30)   NOT NULL,
    HourlyRate DECIMAL(8,2)  NOT NULL
);

CREATE TABLE dbo.Timecard (
    TimecardId INT          NOT NULL IDENTITY(1,1) PRIMARY KEY,
    EmployeeId INT          NOT NULL REFERENCES dbo.Employee(EmployeeId),
    JobId      INT          NOT NULL REFERENCES dbo.Job(JobId),
    PhaseCode  VARCHAR(20)  NOT NULL,
    WorkDate   DATE         NOT NULL,
    Hours      DECIMAL(5,2) NOT NULL CHECK (Hours > 0 AND Hours <= 24)
);

CREATE TABLE dbo.JobCostDetail (
    CostId     BIGINT        NOT NULL IDENTITY(1,1) PRIMARY KEY,
    JobId      INT           NOT NULL,
    PhaseCode  VARCHAR(20)   NOT NULL,
    Source     VARCHAR(2)    NOT NULL CHECK (Source IN ('AP','PR')),  -- Accounts Payable / Payroll
    SourceRef  INT           NOT NULL,
    PostedDate DATE          NOT NULL,
    Amount     DECIMAL(14,2) NOT NULL
);
