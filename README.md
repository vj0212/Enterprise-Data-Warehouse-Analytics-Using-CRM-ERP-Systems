# From CRM orders to a Power BI sales report

**SQL Server · T-SQL · Power BI**  
[Run the example](#run-the-example) · [Star schema](Documentation/Star_Schema.png) · [Data flow](Documentation/Data_Flow.png) · [SQL checks](.github/workflows/warehouse.yml)

How many shoppers came back? The answer depends on what counts as a return. This warehouse joins six CRM and ERP extracts, builds a sales model and computes two measures side by side. The small example below lets you trace each result to the individual orders.

![Power BI overview showing the original sales and customer cards](PowerBI/KPI_Cards.png)

*Original dashboard, shown for context. The six synthetic CSVs in this repository produce the worked example below.*

## Follow one order through the warehouse

[Order A](demo/source_crm/sales_details.csv) has two lines worth 40 and 10. It contributes 50 in revenue and **one** order. Order B has a missing sale recorded as zero. The cleaning rule recovers 20 from one unit at 20. Both orders belong to the same shopper.

| Layer | What one row represents | Key decisions |
| --- | --- | --- |
| [Bronze](Bronze_Layer/SQLQuery2.sql) | An input record in one of six typed tables | Use a server-readable folder. Reload all six tables in one transaction. |
| [Silver](Silver_Layer/Silver_Level_Stored_Procedure.sql) | A cleaned customer, product version, sales line or ERP attribute record | Keep the latest CRM customer, normalize ERP keys, derive product end dates and convert integer dates. |
| [Gold](Gold_Layer/GoldLayer2.sql) | A sales line joined to one customer and one current product | Validate the join before aggregating. The same order number may appear on several lines. |
| [Customer report](Gold_Layer/Complex_Query.sql) | A customer with a dated sale | Count distinct orders, sum spending, measure month boundaries and assign a segment. |
| [Sales KPIs](Gold_Layer/KPIs.sql) | One summary of the loaded data | Aggregate lines by order before averaging. Calculate customer measures from the customer report. |

[Architecture diagram](Documentation/Warehouse_Architecture.png) · [Planning notes](Planning/) · [Customer dimension](Gold_Layer/Gold_Layer.sql)

## Run the example

Use Windows PowerShell with SQL Server Express LocalDB 2019 or later and the ODBC `sqlcmd` utility on PATH. From the repository root, use a fresh LocalDB instance and a checkout path without apostrophes. The commands use your Windows account. Power BI and the original extracts are optional.

```powershell
sqllocaldb create ProjectDemo -s
$env:DataRoot = (Resolve-Path .\demo).Path
sqlcmd -S "(localdb)\ProjectDemo" -E -b -i demo.sql
```

[demo.sql](demo.sql) creates `DataWarehouse`, loads the [six files](demo/), builds the views and runs [assertions](demo/check.sql). It stops if the database already exists. Look for `Warehouse example passed.` To repeat just the checks on the same instance, use `sqlcmd -S "(localdb)\ProjectDemo" -E -b -i demo/check.sql`.

### What to expect

| Metric | Expected | Calculation |
| --- | ---: | --- |
| Sales lines / orders | 6 / 5 | Order A occupies two lines |
| Revenue | 120.00 | 50 + 20 + 10 + 20 + 20 |
| Average order value | 24.00 | 120 divided by 5 distinct orders |
| Purchasing customers | 3 | C01, C02 and C03 |
| Repeat buyers | 2 of 3 (66.667%) | C01 and C02 placed at least two orders |
| Purchase span over one month | 1 of 3 (33.333%) | Only C01 crossed at least two calendar month boundaries |

C02 ordered twice in April. That shopper counts as a repeat buyer and has a month span of zero. For cohort retention, choose an acquisition period and a follow-up window, then restrict the denominator to customers with enough observation time.

```sql
SELECT Customer_Number, Total_Orders, Total_Sales, Lifespan_As_Customers_In_Months
FROM gold.Customers_Report
ORDER BY Customer_Number;

SELECT * FROM gold.sales_kpis;
```

## Reading the original dashboard

The [customer dashboard](PowerBI/Customer_Segmentation_and_Trends.png) and [product dashboard](PowerBI/Products_Info.png) show the earlier Power BI analysis. The original extracts and Power BI workbook are absent from this repository. The following values are transcribed from the cards, so the SQL demo cannot independently verify them.

- The customer card reads **18.484K**, or 18,484 customer keys. Check the visual's aggregation before treating it as a distinct count.
- The **7K** returning-customer card is rounded. Its measure counts distinct customer keys with `Lifespan_As_Customers_In_Months > 1`. An exact retention percentage cannot be inferred from these two cards.
- The revenue and average order cards display **₹29.356M** and **₹486.05**. The SQL example computes order value explicitly from line amounts.
- In the customer view, **New** means fewer than 12 month boundaries between purchases. At 12 or more, total sales above 5,000 qualify as **VIP** and the remaining customers are **Regular**.

## Running with your own extracts

Use a separate, empty instance. Match the [demo layouts](demo/) including column order, UTF-8 encoding, a header and LF line endings. SQL Server needs read access to the files. Use trusted paths only. Keep private exports outside version control.

1. Run [setup.sql](setup.sql) once using `sqlcmd -b` from the repository root.
2. Run [Bronze_Layer/SQLQuery3.sql](Bronze_Layer/SQLQuery3.sql) against that instance with the environment variable `$env:DataRoot` set to the absolute folder containing `source_crm` and `source_erp`.
3. Execute `EXEC silver.load_silver` in `DataWarehouse`. Both loaders replace their own layer in full, each in a separate transaction.
4. Run [verify.sql](verify.sql) with `sqlcmd -b`. It checks join cardinality, missing facts and keys, order ownership and agreement between customer and fact sales. Inspect `gold.sales_kpis` before connecting Power BI.

Use the entry scripts above. The other layer scripts include exploratory queries and manual refresh steps. [Data_Analytics.sql](Gold_Layer/Data_Analytics.sql) is an independent import of prebuilt Gold extracts with a different schema.

### Modeling limits

- The sample assumes positive sales without discounts or returns. Where quantity and absolute unit price are positive, their product takes precedence over the recorded amount. Revisit that rule before handling refunds or discounts.
- Each sale uses the latest product attributes. View keys come from `ROW_NUMBER()` and may change across full refreshes. Keep the facts and dimensions in one consistent snapshot.
- `DATEDIFF(month, ...)` counts calendar boundaries. Monthly spending uses the inclusive month count, including the first month.
