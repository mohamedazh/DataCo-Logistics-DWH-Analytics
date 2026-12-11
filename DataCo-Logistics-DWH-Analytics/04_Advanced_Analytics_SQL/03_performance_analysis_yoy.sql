/* ===============================================================================
   PROJECT 2: ADVANCED SQL ANALYTICS PROJECT
   SCRIPT 03: COMPARATIVE PERFORMANCE ANALYSIS (YOY & HISTORICAL BENCHMARK)
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
   
   BUSINESS QUESTION:
   "How does each product category's annual unit sales compare against its own 
    historical average benchmark and its previous year's performance (YoY)?"
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

WITH Yearly_Category_Sales AS (
    -- Step 1: Aggregate annual units sold per category across full calendar years
    SELECT 
        od.[Year]                       AS Order_Year,
        c.[Category_Name]               AS Category_Name,
        SUM(f.[Order_Item_Quantity])    AS Current_Units_Sold
    FROM [gold].[vw_Fact_Order_Line_Item] f
    INNER JOIN [gold].[vw_Dim_Date] od 
        ON f.[Order_Date_SK] = od.[Date_SK]
    INNER JOIN [gold].[vw_Dim_Category] c 
        ON f.[Category_SK] = c.[Category_SK]
    WHERE od.[Year] IN (2015, 2016, 2017) -- Exclude partial year 2018 for fair YoY comparison
      AND c.[Category_Name] <> 'Unknown'
    GROUP BY 
        od.[Year],
        c.[Category_Name]
)
-- Step 2: Evaluate each category against its multi-year average and prior year (YoY)
SELECT 
    Order_Year,
    Category_Name,
    Current_Units_Sold,
    CAST(AVG(Current_Units_Sold) OVER (
        PARTITION BY Category_Name
    ) AS DECIMAL(10,2))                                         AS Avg_Category_Units,
    CAST(Current_Units_Sold - AVG(Current_Units_Sold) OVER (
        PARTITION BY Category_Name
    ) AS DECIMAL(10,2))                                         AS Diff_From_Avg,
    CASE 
        WHEN Current_Units_Sold > AVG(Current_Units_Sold) OVER (PARTITION BY Category_Name) THEN 'Above Avg'
        WHEN Current_Units_Sold < AVG(Current_Units_Sold) OVER (PARTITION BY Category_Name) THEN 'Below Avg'
        ELSE 'At Avg'
    END                                                         AS Benchmark_Status,
    LAG(Current_Units_Sold) OVER (
        PARTITION BY Category_Name 
        ORDER BY Order_Year
    )                                                           AS Prev_Year_Units,
    Current_Units_Sold - LAG(Current_Units_Sold) OVER (
        PARTITION BY Category_Name 
        ORDER BY Order_Year
    )                                                           AS YoY_Diff,
    CASE 
        WHEN LAG(Current_Units_Sold) OVER (PARTITION BY Category_Name ORDER BY Order_Year) IS NULL THEN 'Baseline Year'
        WHEN Current_Units_Sold > LAG(Current_Units_Sold) OVER (PARTITION BY Category_Name ORDER BY Order_Year) THEN 'Growth'
        WHEN Current_Units_Sold < LAG(Current_Units_Sold) OVER (PARTITION BY Category_Name ORDER BY Order_Year) THEN 'Decline'
        ELSE 'No Change'
    END                                                         AS YoY_Trend
FROM Yearly_Category_Sales
ORDER BY Category_Name, Order_Year;