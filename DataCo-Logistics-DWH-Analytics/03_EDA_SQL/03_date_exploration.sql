/* ===============================================================================
   PROJECT 1: SQL EXPLORATORY DATA ANALYSIS (EDA)
   STEP 03:   DATE & TEMPORAL BOUNDARIES EXPLORATION
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. استكشاف الحدود الزمنية لتواريخ الطلبات وتواريخ الشحن الفعلية في طبقة Gold
SELECT 
    MIN(od.[Full_Date])                                      AS First_Order_Date,
    MAX(od.[Full_Date])                                      AS Last_Order_Date,
    DATEDIFF(YEAR,  MIN(od.[Full_Date]), MAX(od.[Full_Date])) AS Order_Span_Years,
    DATEDIFF(MONTH, MIN(od.[Full_Date]), MAX(od.[Full_Date])) AS Order_Span_Months,
    MIN(sd.[Full_Date])                                      AS First_Ship_Date,
    MAX(sd.[Full_Date])                                      AS Last_Ship_Date
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Date] od 
    ON f.[Order_Date_SK] = od.[Date_SK]
INNER JOIN [gold].[vw_Dim_Date] sd 
    ON f.[Ship_Date_SK]  = sd.[Date_SK]
WHERE od.[Full_Date] > '1900-01-01'
  AND sd.[Full_Date] > '1900-01-01';

-- 2. استعراض التغطية الزمنية للطلبات حسب السنوات وعدد الأشهر النشطة في كل سنة
SELECT 
    od.[Year]                       AS Order_Year,
    COUNT(DISTINCT od.[Month])      AS Active_Months_Count,
    MIN(od.[Full_Date])             AS Year_Start_Date,
    MAX(od.[Full_Date])             AS Year_End_Date,
    COUNT(f.[Order_Item_ID])        AS Total_Line_Items
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Date] od 
    ON f.[Order_Date_SK] = od.[Date_SK]
WHERE od.[Full_Date] > '1900-01-01'
GROUP BY od.[Year]
ORDER BY od.[Year];