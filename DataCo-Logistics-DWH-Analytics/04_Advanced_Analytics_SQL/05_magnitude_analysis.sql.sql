/* ===============================================================================
   PROJECT 1: SQL EXPLORATORY DATA ANALYSIS (EDA)
   STEP 05:   MAGNITUDE ANALYSIS (MEASURES BY DIMENSIONS)
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. تحليل الحجم والأداء اللوجستي حسب السوق الجغرافي (Market)
SELECT 
    g.[Market]                                              AS Market,
    COUNT(DISTINCT f.[Order_ID])                            AS Total_Orders,
    COUNT(f.[Order_Item_ID])                                AS Total_Line_Items,
    SUM(f.[Order_Item_Quantity])                            AS Total_Units,
    CAST(AVG(f.[Days_Shipping_Real]) AS DECIMAL(10,2))      AS Avg_Real_Days,
    CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))  AS Avg_Delay_Days
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Geography] g 
    ON f.[Geography_SK] = g.[Geography_SK]
GROUP BY g.[Market]
ORDER BY Total_Line_Items DESC;

-- 2. تحليل الحجم حسب شريحة العملاء (Customer Segment)
SELECT 
    c.[Customer_Segment]                                    AS Customer_Segment,
    COUNT(DISTINCT c.[Customer_SK])                         AS Unique_Customers,
    COUNT(DISTINCT f.[Order_ID])                            AS Total_Orders,
    SUM(f.[Order_Item_Quantity])                            AS Total_Units,
    CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))  AS Avg_Delay_Days
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Customer] c 
    ON f.[Customer_SK] = c.[Customer_SK]
GROUP BY c.[Customer_Segment]
ORDER BY Total_Orders DESC;

-- 3. تحليل الأداء اللوجستي حسب طريقة الشحن (Shipping Mode)
SELECT 
    fs.[Shipping_Mode]                                      AS Shipping_Mode,
    COUNT(f.[Order_Item_ID])                                AS Total_Line_Items,
    CAST(AVG(f.[Days_Shipment_Scheduled]) AS DECIMAL(10,2)) AS Avg_Scheduled_Days,
    CAST(AVG(f.[Days_Shipping_Real]) AS DECIMAL(10,2))      AS Avg_Real_Days,
    CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))  AS Avg_Delay_Days
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Fulfillment_Status] fs 
    ON f.[Fulfillment_Status_SK] = fs.[Fulfillment_Status_SK]
GROUP BY fs.[Shipping_Mode]
ORDER BY Avg_Delay_Days DESC;

-- 4. تحليل التوزيع حسب حالة التوصيل (Delivery Status)
SELECT 
    fs.[Delivery_Status]                                    AS Delivery_Status,
    COUNT(f.[Order_Item_ID])                                AS Total_Line_Items,
    COUNT(DISTINCT f.[Order_ID])                            AS Total_Orders,
    CAST(AVG(f.[Fulfillment_Delay_Days]) AS DECIMAL(10,2))  AS Avg_Delay_Days
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Fulfillment_Status] fs 
    ON f.[Fulfillment_Status_SK] = fs.[Fulfillment_Status_SK]
GROUP BY fs.[Delivery_Status]
ORDER BY Total_Line_Items DESC;