-- =====================================================================
-- SalesBottleneck.sql  |  Regional Sales 2025 - Bottleneck Analysis

-- =====================================================================

-- ---------------------------------------------------------------------
-- 0. TABLE SETUP 
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS sales;
CREATE TABLE sales (
    OrderID      TEXT PRIMARY KEY,
    Date         TEXT,            -- ISO date YYYY-MM-DD
    CustomerID   TEXT,
    Region       TEXT,
    ProductName  TEXT,
    Category     TEXT,
    Quantity     INTEGER,
    UnitPrice    REAL,
    TotalAmount  REAL,            -- Quantity x UnitPrice
    OrderStatus  TEXT,            -- Completed / Cancelled / Returned
    SalesAgent   TEXT
);


-- Data quality check: TotalAmount must equal Quantity x UnitPrice
SELECT COUNT(*) AS mismatched_rows
FROM sales
WHERE ABS(TotalAmount - Quantity * UnitPrice) > 0.01;

-- ---------------------------------------------------------------------
-- Q1. MONTHLY TREND OF SALES ACROSS ALL REGIONS
--     (Completed revenue = realised sales; gross shown for comparison)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS q1_monthly_sales_trend;
CREATE TABLE q1_monthly_sales_trend AS
SELECT  strftime('%Y-%m', Date)                                              AS Month,
        Region,
        COUNT(*)                                                             AS Orders,
        ROUND(SUM(CASE WHEN OrderStatus = 'Completed' THEN TotalAmount END),2) AS CompletedSales,
        ROUND(SUM(TotalAmount),2)                                            AS GrossSales
FROM    sales
GROUP BY strftime('%Y-%m', Date), Region
ORDER BY Month, Region;

-- Company-wide monthly total with month-over-month growth
DROP TABLE IF EXISTS q1b_monthly_total_mom;
CREATE TABLE q1b_monthly_total_mom AS
WITH m AS (
    SELECT strftime('%Y-%m', Date) AS Month,
           SUM(CASE WHEN OrderStatus='Completed' THEN TotalAmount ELSE 0 END) AS CompletedSales
    FROM sales GROUP BY 1
)
SELECT Month,
       ROUND(CompletedSales,2) AS CompletedSales,
       ROUND(100.0 * (CompletedSales - LAG(CompletedSales) OVER (ORDER BY Month))
             / LAG(CompletedSales) OVER (ORDER BY Month), 2) AS MoM_Growth_Pct
FROM m ORDER BY Month;

-- ---------------------------------------------------------------------
-- Q2. % OF CANCELLED AND RETURNED ORDERS PER REGION
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS q2_cancel_return_pct;
CREATE TABLE q2_cancel_return_pct AS
SELECT  Region,
        COUNT(*)                                                        AS TotalOrders,
        SUM(OrderStatus = 'Cancelled')                                  AS CancelledOrders,
        SUM(OrderStatus = 'Returned')                                   AS ReturnedOrders,
        ROUND(100.0 * SUM(OrderStatus = 'Cancelled') / COUNT(*), 2)     AS Cancelled_Pct,
        ROUND(100.0 * SUM(OrderStatus = 'Returned')  / COUNT(*), 2)     AS Returned_Pct,
        ROUND(100.0 * SUM(OrderStatus IN ('Cancelled','Returned')) / COUNT(*), 2) AS Combined_Loss_Pct
FROM    sales
GROUP BY Region
ORDER BY Combined_Loss_Pct DESC;

-- ---------------------------------------------------------------------
-- Q3. TOP 3 REGIONS AND TOP 3 PRODUCTS WITH MOST REVENUE LOSS
--     Revenue loss = TotalAmount of Cancelled + Returned orders
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS q3a_top3_regions_loss;
CREATE TABLE q3a_top3_regions_loss AS
SELECT  Region,
        ROUND(SUM(CASE WHEN OrderStatus='Cancelled' THEN TotalAmount ELSE 0 END),2) AS CancelledLoss,
        ROUND(SUM(CASE WHEN OrderStatus='Returned'  THEN TotalAmount ELSE 0 END),2) AS ReturnedLoss,
        ROUND(SUM(TotalAmount),2)                                                   AS TotalRevenueLoss
FROM    sales
WHERE   OrderStatus IN ('Cancelled','Returned')
GROUP BY Region
ORDER BY TotalRevenueLoss DESC
LIMIT 3;

DROP TABLE IF EXISTS q3b_top3_products_loss;
CREATE TABLE q3b_top3_products_loss AS
SELECT  ProductName, Category,
        ROUND(SUM(CASE WHEN OrderStatus='Cancelled' THEN TotalAmount ELSE 0 END),2) AS CancelledLoss,
        ROUND(SUM(CASE WHEN OrderStatus='Returned'  THEN TotalAmount ELSE 0 END),2) AS ReturnedLoss,
        ROUND(SUM(TotalAmount),2)                                                   AS TotalRevenueLoss
FROM    sales
WHERE   OrderStatus IN ('Cancelled','Returned')
GROUP BY ProductName, Category
ORDER BY TotalRevenueLoss DESC
LIMIT 3;

-- ---------------------------------------------------------------------
-- Q4. AVERAGE ORDER VALUE BY PRODUCT CATEGORY (Completed orders)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS q4_aov_by_category;
CREATE TABLE q4_aov_by_category AS
SELECT  Category,
        COUNT(*)                     AS CompletedOrders,
        ROUND(AVG(TotalAmount),2)    AS AvgOrderValue
FROM    sales
WHERE   OrderStatus = 'Completed'
GROUP BY Category
ORDER BY AvgOrderValue DESC;

-- ---------------------------------------------------------------------
-- Q5. TOP 5 PERFORMING SALES AGENTS (by Completed revenue)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS q5_top5_agents;
CREATE TABLE q5_top5_agents AS
SELECT  SalesAgent, Region,
        COUNT(*)                   AS CompletedOrders,
        ROUND(SUM(TotalAmount),2)  AS CompletedRevenue,
        RANK() OVER (ORDER BY SUM(TotalAmount) DESC) AS Rnk
FROM    sales
WHERE   OrderStatus = 'Completed'
GROUP BY SalesAgent, Region
ORDER BY CompletedRevenue DESC
LIMIT 5;

-- ---------------------------------------------------------------------
-- Q6. CATEGORY-WISE TOTAL SALES AND % CONTRIBUTION TO GRAND TOTAL
--     (Completed sales; window function gives the grand total)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS q6_category_contribution;
CREATE TABLE q6_category_contribution AS
SELECT  Category,
        ROUND(SUM(TotalAmount),2) AS CompletedSales,
        ROUND(100.0 * SUM(TotalAmount) / SUM(SUM(TotalAmount)) OVER (), 2) AS Contribution_Pct
FROM    sales
WHERE   OrderStatus = 'Completed'
GROUP BY Category
ORDER BY CompletedSales DESC;

-- ---------------------------------------------------------------------
-- Q7. CUSTOMERS WITH HIGHEST FREQUENCY OF RETURNS (>= 3 returns)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS q7_frequent_returners;
CREATE TABLE q7_frequent_returners AS
SELECT  CustomerID,
        COUNT(*)                   AS ReturnCount,
        ROUND(SUM(TotalAmount),2)  AS ReturnedValue,
        GROUP_CONCAT(DISTINCT Region) AS Regions
FROM    sales
WHERE   OrderStatus = 'Returned'
GROUP BY CustomerID
HAVING  COUNT(*) >= 3
ORDER BY ReturnCount DESC, ReturnedValue DESC;

-- =====================================================================
-- SUPPORTING QUERIES 
-- =====================================================================

-- S1. Region x Category completed-sales matrix (heatmap source)
DROP TABLE IF EXISTS s1_region_category_matrix;
CREATE TABLE s1_region_category_matrix AS
SELECT Region, Category, ROUND(SUM(TotalAmount),2) AS CompletedSales
FROM sales WHERE OrderStatus='Completed'
GROUP BY Region, Category ORDER BY Region, Category;

-- S2. Order status by region (stacked bar source)
DROP TABLE IF EXISTS s2_status_by_region;
CREATE TABLE s2_status_by_region AS
SELECT Region, OrderStatus, COUNT(*) AS Orders, ROUND(SUM(TotalAmount),2) AS Value
FROM sales GROUP BY Region, OrderStatus ORDER BY Region, OrderStatus;

-- S3. Are certain agents linked to more cancellations?
DROP TABLE IF EXISTS s3_agent_cancellation_rate;
CREATE TABLE s3_agent_cancellation_rate AS
SELECT SalesAgent, Region,
       COUNT(*) AS Orders,
       ROUND(100.0 * SUM(OrderStatus='Cancelled') / COUNT(*), 2) AS Cancelled_Pct,
       ROUND(100.0 * SUM(OrderStatus='Returned')  / COUNT(*), 2) AS Returned_Pct,
       ROUND(SUM(CASE WHEN OrderStatus='Completed' THEN TotalAmount ELSE 0 END),2) AS CompletedRevenue
FROM sales GROUP BY SalesAgent, Region ORDER BY Cancelled_Pct DESC;

-- S4. Most returned products
DROP TABLE IF EXISTS s4_returns_by_product;
CREATE TABLE s4_returns_by_product AS
SELECT ProductName, Category,
       COUNT(*) AS Orders,
       SUM(OrderStatus='Returned') AS ReturnedOrders,
       ROUND(100.0 * SUM(OrderStatus='Returned') / COUNT(*), 2) AS Return_Rate_Pct
FROM sales GROUP BY ProductName, Category ORDER BY ReturnedOrders DESC;

-- S5. Region summary scorecard (underperformance check)
DROP TABLE IF EXISTS s5_region_scorecard;
CREATE TABLE s5_region_scorecard AS
SELECT Region,
       ROUND(SUM(CASE WHEN OrderStatus='Completed' THEN TotalAmount ELSE 0 END),2) AS CompletedRevenue,
       ROUND(100.0 * SUM(CASE WHEN OrderStatus='Completed' THEN TotalAmount ELSE 0 END)
             / SUM(TotalAmount), 2) AS RevenueRealisation_Pct,
       ROUND(AVG(CASE WHEN OrderStatus='Completed' THEN TotalAmount END),2) AS AvgOrderValue
FROM sales GROUP BY Region ORDER BY RevenueRealisation_Pct;

-- S6. Repeat returners by region (is dissatisfaction concentrated?)
DROP TABLE IF EXISTS s6_returns_by_region_category;
CREATE TABLE s6_returns_by_region_category AS
SELECT Region, Category,
       ROUND(100.0 * SUM(OrderStatus='Returned')  / COUNT(*), 2) AS Returned_Pct,
       ROUND(100.0 * SUM(OrderStatus='Cancelled') / COUNT(*), 2) AS Cancelled_Pct
FROM sales GROUP BY Region, Category ORDER BY Returned_Pct DESC;