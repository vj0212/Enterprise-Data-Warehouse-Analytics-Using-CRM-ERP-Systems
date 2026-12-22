-- Only a fixed list of six sources may be loaded. The root is a server-side path.
CREATE OR ALTER PROCEDURE bronze.load_bronze
    @source_root nvarchar(2048)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(TRIM(@source_root), N'') IS NULL
        THROW 51001, 'Supply a server-readable source directory.', 1;

    DECLARE @sep nchar(1) = CASE WHEN CHARINDEX(N'\', @source_root) > 0 THEN N'\' ELSE N'/' END;
    IF RIGHT(@source_root, 1) NOT IN (N'/', N'\')
        SET @source_root += @sep;
    DECLARE @sources TABLE (id int PRIMARY KEY, tbl sysname, rel nvarchar(150));
    INSERT INTO @sources VALUES
        (1,N'crm_cust_info',N'source_crm/cust_info.csv'),
        (2,N'crm_prd_info',N'source_crm/prd_info.csv'),
        (3,N'crm_sales_details',N'source_crm/sales_details.csv'),
        (4,N'erp_loc_a101',N'source_erp/LOC_A101.csv'),
        (5,N'erp_cust_az12',N'source_erp/CUST_AZ12.csv'),
        (6,N'erp_px_cat_g1v2',N'source_erp/PX_CAT_G1V2.csv');
    DECLARE @i int = 1, @target nvarchar(260), @file nvarchar(max), @sql nvarchar(max);
    BEGIN TRY
        BEGIN TRANSACTION;
        WHILE @i <= 6
        BEGIN
            SELECT @target = N'bronze.' + QUOTENAME(tbl),
                   @file = @source_root + REPLACE(rel, N'/', @sep)
            FROM @sources WHERE id = @i;
            SET @sql = N'TRUNCATE TABLE ' + @target + N';
                BULK INSERT ' + @target + N' FROM ''' + REPLACE(@file, N'''', N'''''') + N'''
                WITH (FORMAT = ''CSV'', FIRSTROW = 2, ROWTERMINATOR = ''0x0A'',
                      CODEPAGE = ''65001'', MAXERRORS = 0, TABLOCK);
                IF NOT EXISTS (SELECT 1 FROM ' + @target + N')
                    THROW 51002, ''Empty source. Import cancelled.'', 1;';
            EXEC sys.sp_executesql @sql;
            SET @i += 1;
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
