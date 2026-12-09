-- Application data problems that cause posting errors or wrong job cost reports
SELECT 'AP line points to a job phase that does not exist' AS issue,
       CONCAT('InvoiceId=', l.InvoiceId, ' Line=', l.LineNum, ' Job=', l.JobId, ' Phase=', l.PhaseCode) AS detail
FROM dbo.APInvoiceLine l
LEFT JOIN dbo.JobPhase p ON p.JobId = l.JobId AND p.PhaseCode = l.PhaseCode
WHERE p.JobId IS NULL
UNION ALL
SELECT 'AP invoice header does not equal sum of lines',
       CONCAT('InvoiceId=', h.InvoiceId, ' header=', h.Amount, ' lines=', ISNULL(SUM(l.Amount), 0))
FROM dbo.APInvoice h LEFT JOIN dbo.APInvoiceLine l ON l.InvoiceId = h.InvoiceId
GROUP BY h.InvoiceId, h.Amount
HAVING h.Amount <> ISNULL(SUM(l.Amount), 0)
UNION ALL
SELECT 'Cost posted to a closed job',
       CONCAT('CostId=', c.CostId, ' Job=', j.JobCode, ' Amount=', c.Amount)
FROM dbo.JobCostDetail c JOIN dbo.Job j ON j.JobId = c.JobId
WHERE j.Status = 'C'
UNION ALL
SELECT 'Duplicate vendor invoice number',
       CONCAT('Vendor=', VendorId, ' VendorInvNo=', VendorInvNo, ' count=', COUNT(*))
FROM dbo.APInvoice
GROUP BY VendorId, VendorInvNo
HAVING COUNT(*) > 1;
