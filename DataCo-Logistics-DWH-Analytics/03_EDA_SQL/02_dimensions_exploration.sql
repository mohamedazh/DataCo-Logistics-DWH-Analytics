/* ===============================================================================
   PROJECT 1: SQL EXPLORATORY DATA ANALYSIS (EDA)
   STEP 02:   DIMENSIONS EXPLORATION
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. استكشاف النطاق الجغرافي (الأسواق والمناطق التابعة لكل سوق)
SELECT DISTINCT 
    [Market],
    [Order_Region]
FROM [gold].[vw_Dim_Geography]
ORDER BY [Market], [Order_Region];

-- 2. استكشاف شرائح العملاء الفريدة
SELECT DISTINCT 
    [Customer_Segment]
FROM [gold].[vw_Dim_Customer]
ORDER BY [Customer_Segment];

-- 3. استكشاف فئات المنتجات المتاحة
SELECT DISTINCT 
    [Category_ID],
    [Category_Name]
FROM [gold].[vw_Dim_Category]
ORDER BY [Category_Name];

-- 4. استكشاف التركيبات اللوجستية وحالات الطلبات والتوصيل النشطة في طبقة Gold
SELECT DISTINCT 
    fs.[Shipping_Mode],
    fs.[Delivery_Status],
    fs.[Order_Status],
    fs.[Payment_Type]
FROM [gold].[vw_Fact_Order_Line_Item] f
INNER JOIN [gold].[vw_Dim_Fulfillment_Status] fs
    ON f.[Fulfillment_Status_SK] = fs.[Fulfillment_Status_SK]
ORDER BY fs.[Shipping_Mode], fs.[Delivery_Status], fs.[Order_Status];