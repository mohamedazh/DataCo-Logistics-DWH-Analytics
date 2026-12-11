/* ===============================================================================
   PROJECT 1: SQL EXPLORATORY DATA ANALYSIS (EDA)
   STEP 04:   MEASURES EXPLORATION (KEY BUSINESS METRICS REPORT)
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- تقرير موحد لكافة المقاييس الرئيسية في طبقة Gold
SELECT 
    '1. Total Active Line Items'        AS Measure_Name,
    CAST(COUNT([Order_Item_ID]) AS DECIMAL(18,2)) AS Measure_Value
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '2. Total Unique Orders',
    CAST(COUNT(DISTINCT [Order_ID]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '3. Total Units Ordered (Quantity)',
    CAST(SUM([Order_Item_Quantity]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '4. Avg Items per Order',
    CAST(COUNT([Order_Item_ID]) * 1.0 / COUNT(DISTINCT [Order_ID]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '5. Avg Real Shipping Days',
    CAST(AVG([Days_Shipping_Real]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '6. Avg Scheduled Shipment Days',
    CAST(AVG([Days_Shipment_Scheduled]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '7. Avg Fulfillment Delay (Days)',
    CAST(AVG([Fulfillment_Delay_Days]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '8. Total Active Customers',
    CAST(COUNT(DISTINCT [Customer_SK]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item]

UNION ALL

SELECT 
    '9. Total Active Product Categories',
    CAST(COUNT(DISTINCT [Category_SK]) AS DECIMAL(18,2))
FROM [gold].[vw_Fact_Order_Line_Item];