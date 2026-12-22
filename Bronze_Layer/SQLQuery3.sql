-- SQLCMD mode. Use only a trusted, server-readable folder.
:On Error exit
USE DataWarehouse;
GO
EXEC bronze.load_bronze @source_root = N'$(DataRoot)';
GO
