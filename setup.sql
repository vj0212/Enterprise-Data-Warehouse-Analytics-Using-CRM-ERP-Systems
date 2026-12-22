:On Error exit
-- Run from the repository root using sqlcmd on a fresh instance.
USE master;
GO
IF DB_ID(N'DataWarehouse') IS NOT NULL
    THROW 51000, 'DataWarehouse already exists. Use a fresh test instance.', 1;
GO
CREATE DATABASE DataWarehouse;
GO
USE DataWarehouse;
GO
CREATE SCHEMA bronze;
GO
CREATE SCHEMA silver;
GO
CREATE SCHEMA gold;
GO
:r Bronze_Layer/SQLQuery1.sql
:r Bronze_Layer/SQLQuery4.sql
:r Bronze_Layer/SQLQuery2.sql
:r Silver_Layer/Silver_Level_Stored_Procedure.sql
:r Gold_Layer/Gold_Layer.sql
:r Gold_Layer/GoldLayer2.sql
:r Gold_Layer/Complex_Query.sql
:r Gold_Layer/KPIs.sql
