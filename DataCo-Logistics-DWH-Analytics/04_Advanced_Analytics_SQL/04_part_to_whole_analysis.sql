/* ===============================================================================
   PROJECT 2: ADVANCED SQL ANALYTICS PROJECT
   SCRIPT 04: PART-TO-WHOLE CONTRIBUTION ANALYSIS
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
   
   BUSINESS QUESTION:
   "What percentage of total orders, units sold, and overall late deliveries 
    does each geographic market and shipping mode contribute?"
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. Market Contribution to Total Volume and Late Deliveries
WITH Market_Summary AS (
    SELECT 
        g.[Market]                                              AS Market,
        COUNT(DISTINCT f.[Order_ID])                            AS Market_Orders,
        SUM(f.[Order_Item_Quantity])                            AS Market_Units,
        SUM(CASE WHEN fs.[Delivery_Status] = 'Late delivery' 
                 THEN 1 ELSE 0 END)                             AS Market_Late_Items
    FROM [gold].[vw_Fact_Order_Line_Item] f
    INNER JOIN [gold].[vw_Dim_Geography] g 
        ON f.[Geography_SK] = g.[Geography_SK]
    INNER JOIN [gold].[vw_Dim_Fulfillment_Status] fs 
        ON f.[Fulfillment_Status_SK] = fs.[Fulfillment_Status_SK]
    GROUP BY g.[Market]
)
SELECT 
    Market,
    Market_Orders,
    CAST(100.0 * Market_Orders / SUM(Market_Orders) OVER () AS DECIMAL(10,2))           AS Pct_Of_Total_Orders,
    Market_Units,
    CAST(100.0 * Market_Units / SUM(Market_Units) OVER () AS DECIMAL(10,2))             AS Pct_Of_Total_Units,
    Market_Late_Items,
    CAST(100.0 * Market_Late_Items / SUM(Market_Late_Items) OVER () AS DECIMAL(10,2))   AS Pct_Of_Total_Late_Items
FROM Market_Summary
ORDER BY Pct_Of_Total_Orders DESC;

-- 2. Shipping Mode Contribution to Overall Late Deliveries
WITH Shipping_Summary AS (
    SELECT 
        fs.[Shipping_Mode]                                      AS Shipping_Mode,
        COUNT(f.[Order_Item_ID])                                AS Total_Mode_Items,
        SUM(CASE WHEN fs.[Delivery_Status] = 'Late delivery' 
                 THEN 1 ELSE 0 END)                             AS Late_Mode_Items
    FROM [gold].[vw_Fact_Order_Line_Item] f
    INNER JOIN [gold].[vw_Dim_Fulfillment_Status] fs 
        ON f.[Fulfillment_Status_SK] = fs.[Fulfillment_Status_SK]
    GROUP BY fs.[Shipping_Mode]
)
SELECT 
    Shipping_Mode,
    Total_Mode_Items,
    CAST(100.0 * Total_Mode_Items / SUM(Total_Mode_Items) OVER () AS DECIMAL(10,2))     AS Pct_Of_Total_Volume,
    Late_Mode_Items,
    CAST(100.0 * Late_Mode_Items / Total_Mode_Items AS DECIMAL(10,2))                   AS Internal_Late_Rate_Pct,
    CAST(100.0 * Late_Mode_Items / SUM(Late_Mode_Items) OVER () AS DECIMAL(10,2))       AS Share_Of_All_Company_Delays_Pct
FROM Shipping_Summary
ORDER BY Share_Of_All_Company_Delays_Pct DESC;