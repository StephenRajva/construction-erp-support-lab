-- Plants realistic data problems so the integrity check has something to find (used by tests and the demo)
INSERT INTO dbo.APInvoice (CompanyId, VendorId, VendorInvNo, InvoiceDate, Amount, Posted)
VALUES (1, 4, 'MER-777', '2026-11-02', 50000.00, 0),   -- header 50,000
       (1, 1, 'RMX-4471', '2026-11-05', 1000.00, 0);   -- duplicate of an existing vendor invoice number
DECLARE @inv INT = (SELECT InvoiceId FROM dbo.APInvoice WHERE VendorInvNo = 'MER-777');
INSERT INTO dbo.APInvoiceLine (InvoiceId, LineNum, JobId, PhaseCode, Amount)
VALUES (@inv, 1, 2, '01-100', 30000.00),               -- lines only 30,000 + below
       (@inv, 2, 2, '99-999', 15000.00);               -- phase that does not exist
DECLARE @dup INT = (SELECT MAX(InvoiceId) FROM dbo.APInvoice WHERE VendorInvNo = 'RMX-4471');
INSERT INTO dbo.APInvoiceLine (InvoiceId, LineNum, JobId, PhaseCode, Amount) VALUES (@dup, 1, 1, '03-300', 1000.00);
INSERT INTO dbo.JobCostDetail (JobId, PhaseCode, Source, SourceRef, PostedDate, Amount)
SELECT JobId, '01-100', 'PR', 1, '2026-11-06', 1920.00 FROM dbo.Job WHERE JobCode = '23-090';  -- closed job
