-- Database users with no matching server login (common after restoring a database to a new server: error 18456 / "login failed")
SELECT dp.name AS database_user, dp.type_desc
FROM sys.database_principals dp
LEFT JOIN sys.server_principals sp ON sp.sid = dp.sid
WHERE dp.type IN ('S', 'U') AND sp.sid IS NULL
  AND dp.authentication_type_desc = 'INSTANCE'
  AND dp.name NOT IN ('guest', 'INFORMATION_SCHEMA', 'sys', 'dbo');
