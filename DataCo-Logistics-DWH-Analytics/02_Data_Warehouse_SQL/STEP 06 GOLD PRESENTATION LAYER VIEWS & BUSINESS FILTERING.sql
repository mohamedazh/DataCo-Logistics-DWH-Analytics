/* ===============================================================================
   STEP 06: GOLD PRESENTATION LAYER VIEWS & BUSINESS FILTERING
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Creates the semantic consumption views in the [gold] schema,
                enforcing business rule filtering (Order_Status IN 'CLOSED', 'COMPLETE')
                while preserving default (-1) Unknown members and star schema integrity.
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. Gold Unified Single-Grain Fact View (Filtered to CLOSED & COMPLETE Orders)
CREATE OR ALTER VIEW [gold].[vw_Fact_Order_Line_Item]
AS
SELECT 
    f.[Order_Item_ID],
    f.[Order_ID],
    f.[Customer_SK],
    f.[Geography_SK],
    f.[Category_SK],
    f.[Fulfillment_Status_SK],
    f.[Order_Date_SK],
    f.[Ship_Date_SK],
    f.[Order_Item_Quantity],
    f.[Days_Shipping_Real],
    f.[Days_Shipment_Scheduled],
    f.[Fulfillment_Delay_Days],
    f.[Line_Item_Count]
FROM [core].[Fact_Order_Line_Item] f
INNER JOIN [core].[Dim_Fulfillment_Status] dfs 
    ON f.[Fulfillment_Status_SK] = dfs.[Fulfillment_Status_SK]
WHERE UPPER(TRIM(dfs.[Order_Status])) IN ('CLOSED', 'COMPLETE');
GO

-- 2. Gold Fulfillment Status Dimension View (Preserving -1 Default Member)
CREATE OR ALTER VIEW [gold].[vw_Dim_Fulfillment_Status]
AS
SELECT 
    dfs.[Fulfillment_Status_SK],
    dfs.[Type],
    dfs.[Shipping_Mode],
    dfs.[Delivery_Status],
    dfs.[Order_Status]
FROM [core].[Dim_Fulfillment_Status] dfs
WHERE dfs.[Fulfillment_Status_SK] = -1
   OR UPPER(TRIM(dfs.[Order_Status])) IN ('CLOSED', 'COMPLETE');
GO

-- 3. Gold Customer Dimension View (Scoped to Active Gold Facts + Default -1)
CREATE OR ALTER VIEW [gold].[vw_Dim_Customer]
AS
SELECT 
    dc.[Customer_SK],
    dc.[Customer_ID],
    dc.[Customer_Segment]
FROM [core].[Dim_Customer] dc
WHERE dc.[Customer_SK] = -1
   OR EXISTS (
       SELECT 1 
       FROM [gold].[vw_Fact_Order_Line_Item] f 
       WHERE f.[Customer_SK] = dc.[Customer_SK]
   );
GO

-- 4. Gold Geography Dimension View (Scoped to Active Gold Facts + Default -1)
CREATE OR ALTER VIEW [gold].[vw_Dim_Geography]
AS
SELECT 
    dg.[Geography_SK],
    dg.[Market],
    dg.[Order_Region]
FROM [core].[Dim_Geography] dg
WHERE dg.[Geography_SK] = -1
   OR EXISTS (
       SELECT 1 
       FROM [gold].[vw_Fact_Order_Line_Item] f 
       WHERE f.[Geography_SK] = dg.[Geography_SK]
   );
GO

-- 5. Gold Category Dimension View (Scoped to Active Gold Facts + Default -1)
CREATE OR ALTER VIEW [gold].[vw_Dim_Category]
AS
SELECT 
    dcat.[Category_SK],
    dcat.[Category_ID],
    dcat.[Category_Name]
FROM [core].[Dim_Category] dcat
WHERE dcat.[Category_SK] = -1
   OR EXISTS (
       SELECT 1 
       FROM [gold].[vw_Fact_Order_Line_Item] f 
       WHERE f.[Category_SK] = dcat.[Category_SK]
   );
GO

-- 6. Gold Conformed Date Dimension View (Scoped to Active Gold Facts + Default -1)
CREATE OR ALTER VIEW [gold].[vw_Dim_Date]
AS
SELECT 
    dd.[Date_SK],
    dd.[Full_Date],
    dd.[Year],
    dd.[Quarter],
    dd.[Month],
    dd.[Month_Name],
    dd.[Day],
    dd.[Day_of_Week],
    dd.[Day_Name]
FROM [core].[Dim_Date] dd
WHERE dd.[Date_SK] = -1
   OR EXISTS (
       SELECT 1 
       FROM [gold].[vw_Fact_Order_Line_Item] f 
       WHERE f.[Order_Date_SK] = dd.[Date_SK] 
          OR f.[Ship_Date_SK]  = dd.[Date_SK]
   );
GO

SELECT 'gold.vw_Fact_Order_Line_Item'   AS Gold_View_Name, COUNT(*) AS Record_Count FROM [gold].[vw_Fact_Order_Line_Item]
UNION ALL
SELECT 'gold.vw_Dim_Customer',           COUNT(*) FROM [gold].[vw_Dim_Customer]
UNION ALL
SELECT 'gold.vw_Dim_Geography',          COUNT(*) FROM [gold].[vw_Dim_Geography]
UNION ALL
SELECT 'gold.vw_Dim_Fulfillment_Status', COUNT(*) FROM [gold].[vw_Dim_Fulfillment_Status]
UNION ALL
SELECT 'gold.vw_Dim_Category',           COUNT(*) FROM [gold].[vw_Dim_Category]
UNION ALL
SELECT 'gold.vw_Dim_Date',               COUNT(*) FROM [gold].[vw_Dim_Date];