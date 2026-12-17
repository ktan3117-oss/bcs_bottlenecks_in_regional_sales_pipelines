# bcs_bottlenecks_in_regional_sales_pipelines
# Regional Sales 2025: Business Bottleneck Analysis

> A SQL + Excel analytics project that identifies underperforming regions, revenue leakage and high-value opportunities for a multi-region retail chain.

![SQL](https://img.shields.io/badge/SQL-SQLite-blue) ![Excel](https://img.shields.io/badge/Dashboard-Excel-green) ![Python](https://img.shields.io/badge/Data%20Generation-Python-yellow) ![Status](https://img.shields.io/badge/Status-Complete-brightgreen)

---

## Table of Contents
1. [Project Overview](#1-project-overview)
2. [Business Problem and Objectives](#2-business-problem-and-objectives)
3. [Dataset](#5-dataset)
4. [Methodology](#6-methodology)
5. [SQL Analysis](#7-sql-analysis)
6. [Excel Dashboard](#8-excel-dashboard)
7. [Key Findings](#9-key-findings)
8. [Recommendations](#10-recommendations)
9. [How to Reproduce](#11-how-to-reproduce)
10. [Tools and Technologies](#12-tools-and-technologies)
11. [Assumptions and Limitations](#13-assumptions-and-limitations)
12. [Author and License](#14-author-and-license)

---

## 1. Project Overview

A retail chain operating in four regions (East, West, North, South) reports inconsistent sales performance. This project acts as a freelance business-analyst engagement: it analyses 60,000 sales transactions from 2025 with **SQL**, then presents the results in an interactive **Excel dashboard** and an executive summary.

| Item | Detail |
|---|---|
| Period covered | 1 Jan 2025 to 31 Dec 2025 |
| Transactions | 60,000 orders |
| Regions / Categories / Products / Agents | 4 / 5 / 20 / 20 |
| Currency | Indian Rupee (₹) |
| Exam format | Standalone business case-based practical (3 hours) |

## 2. Business Problem and Objectives

**Problem:** Sales are inconsistent across regions, and it is unclear where revenue is being lost and why.

**Objectives**
- Identify bottlenecks and underperforming regions.
- Quantify revenue lost to cancellations and returns.
- Evaluate agent, product and category performance.
- Locate concentrated customer dissatisfaction.
- Recommend data-driven corrective actions.

**Questions answered**
1. Which region is underperforming, and why?
2. Are certain agents associated with more cancellations?
3. Which category needs promotion or improvement?
4. Is customer dissatisfaction concentrated in one region?


## 3. Dataset

`RegionalSales2025.csv` was generated programmatically (Python, fixed random seed for reproducibility) to simulate realistic retail behaviour, including seasonality, regional differences and agent-level patterns.

| Column | Description |
|---|---|
| `OrderID` | Unique order identifier |
| `Date` | Date of transaction (YYYY-MM-DD) |
| `CustomerID` | Unique customer |
| `Region` | East, West, North or South |
| `ProductName` | Name of product |
| `Category` | Electronics, Fashion, Grocery, Home & Kitchen, Sports & Fitness |
| `Quantity` | Units sold |
| `UnitPrice` | Unit selling price |
| `TotalAmount` | Quantity × UnitPrice |
| `OrderStatus` | Completed, Cancelled or Returned |
| `SalesAgent` | Agent assigned to the region (5 per region) |

**Data quality check:** `TotalAmount = Quantity × UnitPrice` holds for all 60,000 rows (0 mismatches).

## 4. Methodology

1. **Generate** the dataset with seasonality (Oct to Dec festive uplift), region-specific cancellation and return rates, agent outliers and repeat returners.
2. **Load** the CSV into SQLite as table `sales`.
3. **Analyse** with SQL: aggregates, `CASE` expressions, window functions (`LAG`, `RANK`, `SUM() OVER`), `HAVING` and CTEs.
4. **Persist** each result as a table and CSV.
5. **Visualise** in Excel with formula-driven tables (`SUMIFS` / `COUNTIFS`), conditional formatting and native charts.
6. **Validate** that dashboard totals match SQL results.
7. **Communicate** findings in the executive summary.

**Metric definitions**

| Metric | Definition |
|---|---|
| Completed Sales | Sum of `TotalAmount` where status is Completed |
| Revenue Loss | Sum of `TotalAmount` where status is Cancelled or Returned |
| Revenue Realisation % | Completed Sales ÷ Gross Order Value |
| Average Order Value | Completed Sales ÷ number of Completed orders |
| Cancellation / Return Rate | Cancelled (or Returned) orders ÷ total orders |

## 5. SQL Analysis

All queries are in `SalesBottleneck.sql` (SQLite dialect; portable to MySQL/PostgreSQL with minor date-function changes).

| # | Question | Techniques |
|---|---|---|
| Q1 | Monthly sales trend across regions (with MoM growth) | `strftime`, `GROUP BY`, `LAG()` |
| Q2 | % cancelled and returned orders per region | conditional aggregation |
| Q3a/b | Top 3 regions / products by revenue loss | `WHERE IN`, `ORDER BY ... LIMIT` |
| Q4 | Average order value by category | `AVG`, filter on Completed |
| Q5 | Top 5 sales agents by completed revenue | `RANK() OVER` |
| Q6 | Category sales and % contribution to grand total | `SUM(SUM()) OVER ()` |
| Q7 | Customers with 3 or more returns | `HAVING COUNT(*) >= 3` |
| S1 to S6 | Region × category matrix, status by region, agent cancellation rates, returns by product, region scorecard, returns by region × category | supporting analyses |

Example (Q6):

```sql
SELECT Category,
       ROUND(SUM(TotalAmount),2) AS CompletedSales,
       ROUND(100.0*SUM(TotalAmount)/SUM(SUM(TotalAmount)) OVER (),2) AS Contribution_Pct
FROM sales
WHERE OrderStatus = 'Completed'
GROUP BY Category
ORDER BY CompletedSales DESC;
```

## 6. Excel Dashboard

`BottleneckDashboard.xlsx` contains four sheets:

| Sheet | Purpose |
|---|---|
| **Dashboard** | Interactive, filter-driven report (892 live formulas, 0 errors) |
| **SQL_Results** | Static copies of the SQL outputs |
| **Calc** | Helper tables (filter criteria, rankings, dropdown lists) |
| **Data** | The 60,000-row source data |

**Filters:** Region, Category and Sales Agent dropdowns (yellow cells). Every KPI, table and chart responds to them.

**Required components**
- **KPI cards:** Total Completed Sales, Total Cancellations, Average Order Value, Most Returned Product.
- **Heatmap:** Region × Category completed sales (colour scale).
- **Stacked bar chart:** Order status by region.
- **Line chart:** Monthly completed sales trend by region.

**Additional detail**
- Second KPI row: Total Orders, Gross Order Value, Revenue Lost, Revenue Realisation %, Cancellation Rate, Return Rate, Units Sold, Returned Orders.
- Region performance scorecard (16 metrics, with realisation rank).
- Cancellation % vs return % by region (clustered column).
- Monthly cancellation/return trend (line) and monthly completed vs lost value (stacked column).
- Category table with contribution % (pie chart) and AOV (column chart).
- Product detail table (20 products) and Top 10 most returned products (ranked, with chart).
- Sales agent leaderboard (all 20 agents, top 5 highlighted) with cancellation-rate chart.
- Key insights and recommended actions panel.

> **Note:** Excel dropdowns are used instead of slicers, because slicers cannot be created programmatically on formula-driven ranges. Each agent belongs to one region, so mismatched Region/Agent combinations correctly show zero.

## 7. Key Findings

**Headline numbers**

| Metric | Value |
|---|---|
| Gross order value | ₹370.4M |
| Completed sales | ₹290.8M (78.5% realisation) |
| Cancelled orders | 6,746 (11.2%) |
| Returned orders | 6,322 (10.5%) |
| Revenue lost | ₹79.6M |
| Average order value | ₹6,197 |

**Regional scorecard**

| Region | Completed Sales | Realisation % | Cancel % | Return % |
|---|---|---|---|---|
| East | ₹84.5M | 84.4% | 7.2% | 8.7% |
| North | ₹80.7M | 83.3% | 8.2% | 8.9% |
| South | ₹68.1M | 77.0% | 9.2% | 14.2% |
| **West** | **₹57.5M** | **67.7%** | **21.5%** | 10.8% |

**Insights**
1. **West underperforms.** It has the lowest sales and 21.5% cancellations, roughly 2.5 to 3 times the other regions, across every category, which points to a process or fulfilment issue.
2. **Two agents are outliers.** Arjun Patel (30.6%) and Manish Desai (24.9%) have far higher cancellation rates than the 6 to 10% seen elsewhere.
3. **Dissatisfaction is concentrated in the South.** It has the highest return rate (14.2%), especially in Electronics and Fashion.
4. **Product quality issues.** Wireless Earbuds (21% returned) and Running Shoes (17%) are returned most. Vacuum Cleaner is the largest revenue loss (₹11.9M).
5. **Category mix.** Home & Kitchen contributes 42% of completed sales, while Grocery contributes only 4.8%.
6. **Seasonality.** Oct to Dec delivers about 30% of annual completed sales, and October jumps 35% over September. June to August is the weakest period.
7. **Serial returners.** 361 customers have returned three or more orders.

**Top revenue-loss regions:** West ₹27.4M, South ₹20.4M, North ₹16.2M.

## 8. Recommendations

| Priority | Action | Target / Impact |
|---|---|---|
| 1 | **West:** root-cause review of cancellations (stock-outs, delivery promise, payment failures); coach or reassign the two outlier agents | Cancellations from 21.5% to under 12%; about ₹9 to 10M recovered |
| 2 | **South:** quality checks, size guides and better descriptions for Electronics and Fashion; review the returns policy | Reduce return rate toward 9% |
| 3 | Pause promotion of Wireless Earbuds and Running Shoes until supplier quality is investigated | Cut avoidable returns |
| 4 | Apply return limits or restocking fees for the 361 repeat returners; survey the worst offenders | Reduce return abuse |
| 5 | **Grocery:** launch bundles and subscriptions | Lift 4.8% share and basket size |
| 6 | Plan inventory and staffing for Oct to Dec; run offers in Jun to Sep | Smooth seasonal volatility |
| 7 | Replicate East's practices (84.4% realisation, top agents) in other regions | Raise network-wide realisation |

## 9. How to Reproduce

**Option A: Explore the deliverables**
1. Open `BottleneckDashboard.xlsx` in Excel (desktop recommended).
2. Use the yellow dropdowns on the **Dashboard** sheet to filter.

**Option B: Re-run the SQL**
```bash
# 1. Open the database
sqlite3 RegionalSales2025.db

# 2. Run the full script (the table setup section is optional; data is already loaded)
.read SalesBottleneck.sql

# 3. Inspect results
SELECT * FROM q2_cancel_return_pct;
```

**Option C: Load the CSV into another database**
```sql
-- SQLite
.mode csv
.import --skip 1 RegionalSales2025.csv sales
```
For MySQL or PostgreSQL, replace `strftime('%Y-%m', Date)` with `DATE_FORMAT(Date,'%Y-%m')` or `TO_CHAR(Date,'YYYY-MM')`, and convert boolean sums such as `SUM(OrderStatus='Cancelled')` to `SUM(CASE WHEN ... THEN 1 ELSE 0 END)` where needed.

## 10. Tools and Technologies

- **SQL (SQLite):** analysis, window functions, CTEs
- **Excel:** formula-driven dashboard (`SUMIFS`, `COUNTIFS`, `INDEX/MATCH`, `LARGE`), conditional formatting, data validation, native charts
- **Python (pandas, NumPy, openpyxl):** dataset generation and workbook build
- **LibreOffice:** formula recalculation and layout verification

## 11. Assumptions and Limitations

- The dataset is **synthetic** (script-generated for this exercise); findings reflect patterns embedded in it, not a real business.
- "Completed Sales" excludes Cancelled and Returned orders. "Revenue loss" is the value of those two statuses combined.
- Returns are treated as full-order returns; partial returns and refunds are not modelled.
- Average Order Value is calculated on Completed orders only.
- Insight text on the dashboard is static (based on the unfiltered dataset); all numbers, tables and charts are live and filter-aware.
- Month is a derived helper column (YYYY-MM) in the Data sheet.
- Dropdown filters replace slicers (see Section 8).
- Excel for the web may render conditional formatting and charts slightly differently from desktop Excel.

## 12. Author and License

**Author:** Freelance Business Analyst (project submission)
**Date:** December 2026
**License:** For educational and assessment purposes. The dataset is synthetic and contains no real customer data.
