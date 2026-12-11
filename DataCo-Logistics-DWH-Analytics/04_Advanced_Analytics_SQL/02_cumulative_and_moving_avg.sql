/* ===============================================================================
   PROJECT 2: ADVANCED SQL ANALYTICS PROJECT
   SCRIPT 02: CUMULATIVE GROWTH & 3-MONTH MOVING AVERAGE ANALYSIS
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
   
   BUSINESS QUESTION:
   "What is the cumulative progression of units sold within each year, and how 
    does the 3-month moving average of fulfillment delay trend over time?"
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

WITH Monthly_Metrics AS (
    -- Step 1: Aggregate base metrics at the monthly grain
    SELECT 
        CAST(DATETRUNC(MONTH, od.[Full_Date]) AS DATE)          AS Order_Month,
        YEAR(od.[Full_Date])                                    AS Order_Year,
        COUNT(DISTINCT f.[Order_ID])                            AS Monthly_Orders,
        SUM(f.[Order_Item_Quantity])                            AS Monthly_Units_Sold,
        CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))  AS Monthly_Avg_Delay
    FROM [gold].[vw_Fact_Order_Line_Item] f
    INNER JOIN [gold].[vw_Dim_Date] od 
        ON f.[Order_Date_SK] = od.[Date_SK]
    WHERE od.[Full_Date] > '1900-01-01'
    GROUP BY 
        DATETRUNC(MONTH, od.[Full_Date]),
        YEAR(od.[Full_Date])
)
-- Step 2: Apply Window Functions for Running Total (per Year) and 3-Month Moving Average
SELECT 
    Order_Month,
    Monthly_Orders,
    Monthly_Units_Sold,
    SUM(Monthly_Units_Sold) OVER (
        PARTITION BY Order_Year 
        ORDER BY Order_Month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                                                           AS YTD_Cumulative_Units,
    Monthly_Avg_Delay,
    CAST(AVG(Monthly_Avg_Delay) OVER (
        ORDER BY Order_Month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS DECIMAL(10,2))                                         AS Moving_Avg_Delay_3M
FROM Monthly_Metrics
ORDER BY Order_Month;