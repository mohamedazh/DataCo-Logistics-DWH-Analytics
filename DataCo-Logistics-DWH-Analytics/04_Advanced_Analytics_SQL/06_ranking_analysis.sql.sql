/* ===============================================================================
   PROJECT 1: SQL EXPLORATORY DATA ANALYSIS (EDA)
   STEP 06:   RANKING ANALYSIS (TOP N & BOTTOM N PERFORMERS)
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. أعلى 10 فئات منتجات من حيث إجمالي الوحدات المطلوبة (باستخدام DENSE_RANK)
SELECT *
FROM (
    SELECT 
        c.[Category_Name]                                           AS Category_Name,
        COUNT(DISTINCT f.[Order_ID])                                AS Total_Orders,
        SUM(f.[Order_Item_Quantity])                                AS Total_Units_Sold,
        CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))      AS Avg_Delay_Days,
        DENSE_RANK() OVER (ORDER BY SUM(f.[Order_Item_Quantity]) DESC) AS Category_Rank
    FROM [gold].[vw_Fact_Order_Line_Item] f
    INNER JOIN [gold].[vw_Dim_Category] c 
        ON f.[Category_SK] = c.[Category_SK]
    GROUP BY c.[Category_Name]
) ranked_categories
WHERE Category_Rank <= 10
ORDER BY Category_Rank;

-- 2. أقل 5 فئات منتجات طلباً (باستثناء Unknown)
SELECT TOP 5
    c.[Category_Name]                                           AS Category_Name,
    COUNT(DISTINCT f.[Order_ID])                                AS Total_Orders,
    SUM(f.[Order_Item_Quantity])                                AS Total_Units_Sold
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Category] c 
    ON f.[Category_SK] = c.[Category_SK]
WHERE c.[Category_Name] <> 'Unknown'
GROUP BY c.[Category_Name]
ORDER BY Total_Units_Sold ASC;

-- 3. أكثر 5 مناطق جغرافية (Order_Region) تسجيلاً لمتوسط التأخير اللوجستي
SELECT TOP 5
    g.[Market]                                                  AS Market,
    g.[Order_Region]                                            AS Order_Region,
    COUNT(f.[Order_Item_ID])                                    AS Total_Line_Items,
    CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))      AS Avg_Delay_Days
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Geography] g 
    ON f.[Geography_SK] = g.[Geography_SK]
WHERE g.[Order_Region] <> 'Unknown'
GROUP BY g.[Market], g.[Order_Region]
ORDER BY Avg_Delay_Days DESC, Total_Line_Items DESC;