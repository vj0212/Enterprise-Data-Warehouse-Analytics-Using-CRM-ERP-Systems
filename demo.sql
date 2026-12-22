:On Error exit
:r setup.sql
:r Bronze_Layer/SQLQuery3.sql
EXEC silver.load_silver;
GO
:r demo/check.sql
