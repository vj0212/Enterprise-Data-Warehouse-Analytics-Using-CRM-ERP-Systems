-- Fail on duplicate joins, ambiguous order ownership and missing reporting fields.
:On Error exit
USE DataWarehouse;
GO
IF NOT EXISTS (SELECT 1 FROM gold.fact_sales)
    THROW 51010, 'No fact rows.', 1;
IF (SELECT COUNT_BIG(*) FROM gold.fact_sales) <> (SELECT COUNT_BIG(*) FROM silver.crm_sales_details)
    THROW 51011, 'A dimension join changed the number of sales lines.', 1;
IF EXISTS (SELECT Customer_id FROM gold.dim_customers GROUP BY Customer_id HAVING COUNT(*) <> 1)
    THROW 51012, 'Duplicate customer ID.', 1;
IF EXISTS (SELECT Product_Number FROM gold.dim_products GROUP BY Product_Number HAVING COUNT(*) <> 1)
    THROW 51013, 'Duplicate active product.', 1;
IF EXISTS (SELECT 1 FROM gold.fact_sales WHERE Customer_Key IS NULL OR Product_Key IS NULL
           OR Order_Number IS NULL OR Sales_Amount IS NULL OR Order_Date IS NULL)
    THROW 51014, 'Incomplete fact. Inspect keys, dates and sales amounts.', 1;
IF EXISTS (SELECT Order_Number FROM gold.fact_sales GROUP BY Order_Number HAVING COUNT(DISTINCT Customer_Key) > 1)
    THROW 51015, 'One order maps to multiple customers.', 1;
IF (SELECT SUM(Sales_Amount) FROM gold.fact_sales) <> (SELECT SUM(Total_Sales) FROM gold.Customers_Report)
    THROW 51016, 'Customer totals do not reconcile with sales.', 1;
SELECT * FROM gold.sales_kpis;
GO
