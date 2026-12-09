# KB-006: Client cannot connect to SQL Server

**Category:** Networking

## Checklist (stop at the first failure)
1. **Name resolution:** `nslookup <sql-server-name>` returns the right IP.
2. **Reachability:** `Test-NetConnection <server> -Port 1433` (Windows) or `nc -vz <server> 1433` - `TcpTestSucceeded : True`.
3. **Named instance:** is it a named instance on a dynamic port? Then UDP 1434 (SQL Browser) must be open, or use `server,port` explicitly.
4. **Firewall:** Windows Firewall / NSG / hosting firewall allows the client IP to TCP 1433.
5. **SQL Server listening:** SQL Server Configuration Manager -> TCP/IP enabled; service running.
6. **Authentication:** error 18456 is a login problem, not network - see KB-003.

## Escalation
Hosted customers: steps 2-5 belong to the hosting partner. Escalate with the results of steps 1-2 attached (docs/escalation-workflow.md).
