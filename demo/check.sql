:On Error exit
:r verify.sql
IF NOT EXISTS (
    SELECT 1 FROM gold.sales_kpis WHERE orders = 5 AND revenue = 120
    AND average_order_value = 24 AND customers = 3 AND repeat_buyers = 2
    AND span_over_one_month = 1 AND repeat_buyer_pct = 66.667 AND span_pct = 33.333
)
    THROW 51100, 'Unexpected KPIs. Only run this check on the bundled example.', 1;
IF NOT EXISTS (SELECT 1 FROM gold.dim_customers WHERE Customer_id = 1 AND First_Name = 'Sample' AND Country = 'Germany')
    THROW 51101, 'Deduplication or location mapping failed.', 1;
IF (SELECT COUNT(*) FROM gold.dim_products) <> 2
    THROW 51102, 'Unexpected active product count.', 1;
IF (SELECT COUNT(*) FROM gold.fact_sales) <> 6
    THROW 51103, 'Expected all six order lines.', 1;
IF NOT EXISTS (SELECT 1 FROM gold.fact_sales WHERE Order_Number = 'B' AND Sales_Amount = 20)
    THROW 51104, 'Expected the repaired sale amount.', 1;
IF NOT EXISTS (SELECT 1 FROM gold.Customers_Report
               WHERE Customer_Number = 'C01' AND Total_Orders = 2 AND Avg_Monthly_Expenditure = 17.5)
    THROW 51105, 'Expected four calendar months and two orders for C01.', 1;
PRINT 'Warehouse example passed.';
GO
