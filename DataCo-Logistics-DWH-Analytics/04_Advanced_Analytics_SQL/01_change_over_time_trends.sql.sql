/* ===============================================================================
   PROJECT 2: ADVANCED SQL ANALYTICS PROJECT
   SCRIPT 01: CHANGE OVER TIME TRENDS (MONTHLY & YEARLY GRANULARITY)
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
   
   BUSINESS QUESTION:
   "How do order volume, units sold, and average fulfillment delay evolve 
    monthly and yearly across the dataset lifespan, and do peak seasons 
    trigger higher shipping delays?"
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. Monthly Trend Analysis (Seasonality & Delay Stability)
SELECT 
    CAST(DATETRUNC(MONTH, od.[Full_Date]) AS DATE)          AS Order_Month,
    COUNT(DISTINCT f.[Order_ID])                            AS Total_Orders,
    COUNT(f.[Order_Item_ID])                                AS Total_Line_Items,
    SUM(f.[Order_Item_Quantity])                            AS Total_Units_Sold,
    CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))  AS Avg_Delay_Days
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Date] od 
    ON f.[Order_Date_SK] = od.[Date_SK]
WHERE od.[Full_Date] > '1900-01-01'
GROUP BY DATETRUNC(MONTH, od.[Full_Date])
ORDER BY Order_Month;

-- 2. Yearly Performance Summary (Macro Trend & Active Coverage)
SELECT 
    od.[Year]                                               AS Order_Year,
    COUNT(DISTINCT od.[Month])                              AS Active_Months,
    COUNT(DISTINCT f.[Customer_SK])                         AS Active_Customers,
    COUNT(DISTINCT f.[Order_ID])                            AS Total_Orders,
    SUM(f.[Order_Item_Quantity])                            AS Total_Units_Sold,
    CAST(AVG(f.[Days_Shipping_Real]) AS DECIMAL(10,2))      AS Avg_Real_Days,
    CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))  AS Avg_Delay_Days
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Date] od 
    ON f.[Order_Date_SK] = od.[Date_SK]
WHERE od.[Full_Date] > '1900-01-01'
GROUP BY od.[Year]
ORDER BY Order_Year;