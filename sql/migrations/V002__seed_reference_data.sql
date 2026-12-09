-- V002: reference and sample data (fictional company, jobs, vendors, crew)
INSERT INTO dbo.Company (CompanyId, Name) VALUES (1, N'Coastal Build Contractors (demo)');

INSERT INTO dbo.Job (CompanyId, JobCode, JobName, Status, ContractAmount) VALUES
 (1, '24-101', N'Riverside Clinic - Phase 1', 'O', 18500000.00),
 (1, '24-102', N'Harbour Road Warehouse',     'O', 42000000.00),
 (1, '23-090', N'Lakeview School Annex',      'C',  9600000.00);

INSERT INTO dbo.JobPhase (JobId, PhaseCode, PhaseName, BudgetAmount)
SELECT j.JobId, p.PhaseCode, p.PhaseName, p.Budget
FROM dbo.Job j
CROSS JOIN (VALUES ('01-100', N'Site work', 1500000.00),
                   ('03-300', N'Cast-in-place concrete', 4200000.00),
                   ('05-120', N'Structural steel', 5100000.00),
                   ('26-050', N'Electrical', 2300000.00)) AS p(PhaseCode, PhaseName, Budget);

INSERT INTO dbo.Vendor (CompanyId, VendorName) VALUES
 (1, N'Sri Balaji Ready Mix'), (1, N'Kaveri Steel Traders'), (1, N'Volt Electricals'), (1, N'Metro Equipment Rentals');

INSERT INTO dbo.Employee (CompanyId, FullName, Craft, HourlyRate) VALUES
 (1, N'R. Kumar', 'Carpenter', 310.00), (1, N'S. Devi', 'Electrician', 360.00), (1, N'M. Arul', 'Laborer', 240.00);

INSERT INTO dbo.APInvoice (CompanyId, VendorId, VendorInvNo, InvoiceDate, Amount, Posted) VALUES
 (1, 1, 'RMX-4471', '2026-10-03', 412000.00, 1),
 (1, 2, 'KST-0912', '2026-10-08', 965500.00, 1),
 (1, 3, 'VE-2210',  '2026-10-15', 128000.00, 0);

INSERT INTO dbo.APInvoiceLine (InvoiceId, LineNum, JobId, PhaseCode, Amount) VALUES
 (1, 1, 1, '03-300', 412000.00),
 (2, 1, 2, '05-120', 700000.00), (2, 2, 1, '05-120', 265500.00),
 (3, 1, 2, '26-050', 128000.00);

INSERT INTO dbo.Timecard (EmployeeId, JobId, PhaseCode, WorkDate, Hours) VALUES
 (1, 1, '03-300', '2026-10-05', 8), (2, 2, '26-050', '2026-10-05', 9.5), (3, 1, '01-100', '2026-10-06', 8);

INSERT INTO dbo.JobCostDetail (JobId, PhaseCode, Source, SourceRef, PostedDate, Amount) VALUES
 (1, '03-300', 'AP', 1, '2026-10-04', 412000.00),
 (2, '05-120', 'AP', 2, '2026-10-09', 700000.00),
 (1, '05-120', 'AP', 2, '2026-10-09', 265500.00);
