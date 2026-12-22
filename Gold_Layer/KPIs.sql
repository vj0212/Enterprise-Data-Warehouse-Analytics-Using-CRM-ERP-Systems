-- Sales lines and customer lifespans have different grains. Aggregate first.
CREATE OR ALTER VIEW gold.sales_kpis AS
WITH orders AS (
    SELECT Order_Number, SUM(Sales_Amount) AS order_value
    FROM gold.fact_sales
    WHERE Order_Date IS NOT NULL AND Order_Number IS NOT NULL
    GROUP BY Order_Number
), order_totals AS (
    SELECT COUNT_BIG(*) AS orders, SUM(order_value) AS revenue,
           AVG(CAST(order_value AS decimal(22,4))) AS average_order_value
    FROM orders
), customer_totals AS (
    SELECT COUNT_BIG(*) AS customers,
           COUNT_BIG(CASE WHEN Lifespan_As_Customers_In_Months > 1 THEN 1 END) AS span_over_one_month,
           COUNT_BIG(CASE WHEN Total_Orders > 1 THEN 1 END) AS repeat_buyers
    FROM gold.Customers_Report
    WHERE Customer_Key IS NOT NULL
)
SELECT o.orders, o.revenue, o.average_order_value,
       c.customers, c.span_over_one_month, c.repeat_buyers,
       CAST(100.0 * c.span_over_one_month / NULLIF(c.customers, 0) AS decimal(7,3)) AS span_pct,
       CAST(100.0 * c.repeat_buyers / NULLIF(c.customers, 0) AS decimal(7,3)) AS repeat_buyer_pct
FROM order_totals o CROSS JOIN customer_totals c;
GO
