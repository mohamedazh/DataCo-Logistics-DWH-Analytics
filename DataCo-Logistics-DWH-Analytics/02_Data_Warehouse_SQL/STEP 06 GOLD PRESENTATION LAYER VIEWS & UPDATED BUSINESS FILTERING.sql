/* ===============================================================================
   STEP 06: GOLD PRESENTATION LAYER VIEWS & UPDATED BUSINESS FILTERING
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Rebuilds BI-ready Star Schema views in [gold] with vw_ prefix
                and enforces updated filter: Exclude Delivery_Status = 'Shipping canceled'.
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- ===============================================================================
-- 1. CLEANUP: DROP NON-PREFIXED VIEWS TO PREVENT DUPLICATE OBJECTS IN [gold]
-- ===============================================================================
DROP VIEW IF EXISTS [gold].[Fact_Order_Line_Item];
DROP VIEW IF EXISTS [gold].[Dim_Customer];
DROP VIEW IF EXISTS [gold].[Dim_Geography];
DROP VIEW IF EXISTS [gold].[Dim_Fulfillment_Status];
DROP VIEW IF EXISTS [gold].[Dim_Category];
DROP VIEW IF EXISTS [gold].[Dim_Date];
GO

-- ===============================================================================
-- 2. CREATE GOLD DIMENSION VIEWS (gold.vw_Dim_*)
-- ===============================================================================

-- View 1: Customer Dimension
CREATE OR ALTER VIEW [gold].[vw_Dim_Customer]
AS
SELECT 
    [Customer_SK],
    [Customer_ID],
    [Customer_Segment]
FROM [core].[Dim_Customer];
GO

-- View 2: Geography Dimension
CREATE OR ALTER VIEW [gold].[vw_Dim_Geography]
AS
SELECT 
    [Geography_SK],
    [Market],
    [Order_Region]
FROM [core].[Dim_Geography];
GO

-- View 3: Fulfillment Status Dimension (Junk Dimension)
CREATE OR ALTER VIEW [gold].[vw_Dim_Fulfillment_Status]
AS
SELECT 
    [Fulfillment_Status_SK],
    [Type]              AS [Payment_Type],
    [Shipping_Mode],
    [Delivery_Status],
    [Order_Status]
FROM [core].[Dim_Fulfillment_Status];
GO

-- View 4: Product Category Dimension
CREATE OR ALTER VIEW [gold].[vw_Dim_Category]
AS
SELECT 
    [Category_SK],
    [Category_ID],
    [Category_Name]
FROM [core].[Dim_Category];
GO

-- View 5: Conformed Date Dimension
CREATE OR ALTER VIEW [gold].[vw_Dim_Date]
AS
SELECT 
    [Date_SK],
    [Full_Date],
    [Year],
    [Quarter],
    [Month],
    [Month_Name],
    [Day],
    [Day_of_Week],
    [Day_Name]
FROM [core].[Dim_Date];
GO

-- ===============================================================================
-- 3. CREATE GOLD UNIFIED FACT VIEW (Exclude Delivery_Status = 'Shipping canceled')
-- ===============================================================================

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
WHERE UPPER(TRIM(dfs.[Delivery_Status])) <> 'SHIPPING CANCELED';
GO