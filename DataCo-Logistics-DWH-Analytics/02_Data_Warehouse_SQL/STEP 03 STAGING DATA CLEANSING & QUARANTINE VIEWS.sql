/* ===============================================================================
   STEP 03: STAGING DATA CLEANSING & QUARANTINE VIEWS
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Extracts the 17 approved source attributes, applies safe type 
                casting (TRY_CAST) and string standardization (TRIM/NULLIF), 
                and segregates malformed records into a quarantine view.
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. Create Quarantine View (Captures any records failing integrity rules)
CREATE OR ALTER VIEW [staging].[vw_quarantine_orders]
AS
SELECT 
    *,
    CASE 
        WHEN Order_Item_Id IS NULL THEN 'Missing Primary Key (Order_Item_Id)'
        WHEN Order_Id IS NULL THEN 'Missing Degenerate Key (Order_Id)'
        WHEN TRY_CAST(TRIM(order_date_DateOrders) AS DATETIME2) IS NULL THEN 'Malformed Order Date'
        WHEN TRY_CAST(TRIM(shipping_date_DateOrders) AS DATETIME2) IS NULL THEN 'Malformed Shipping Date'
        WHEN Order_Item_Quantity IS NULL OR Order_Item_Quantity <= 0 THEN 'Invalid Line Item Quantity'
        ELSE 'Unknown Validation Failure'
    END AS Quarantine_Reason
FROM [staging].[stg_orders_raw]
WHERE Order_Item_Id IS NULL
   OR Order_Id IS NULL
   OR TRY_CAST(TRIM(order_date_DateOrders) AS DATETIME2) IS NULL
   OR TRY_CAST(TRIM(shipping_date_DateOrders) AS DATETIME2) IS NULL
   OR Order_Item_Quantity IS NULL
   OR Order_Item_Quantity <= 0;
GO

-- 2. Create Clean Staging View (17 Approved V4.1 Attributes with Zero-NULL Safeguards)
CREATE OR ALTER VIEW [staging].[vw_clean_orders]
AS
SELECT 
    -- Primary & Degenerate Keys (Standardized to VARCHAR(50) per V4.1 Spec)
    CAST(Order_Item_Id AS VARCHAR(50))                                              AS Order_Item_ID,
    CAST(Order_Id AS VARCHAR(50))                                                   AS Order_ID,

    -- Role-Playing Date Attributes (Safe Cast to DATE)
    CAST(TRY_CAST(TRIM(order_date_DateOrders) AS DATETIME2) AS DATE)                AS Order_Date,
    CAST(TRY_CAST(TRIM(shipping_date_DateOrders) AS DATETIME2) AS DATE)             AS Ship_Date,

    -- Natural Keys (Handled with Default '-1' for Unknown Mapping)
    COALESCE(NULLIF(CAST(Customer_Id AS VARCHAR(50)), ''), '-1')                    AS Customer_ID,
    COALESCE(NULLIF(CAST(Category_Id AS VARCHAR(50)), ''), '-1')                    AS Category_ID,

    -- Descriptive Dimension Attributes (Trimmed & Standardized to 'Unknown')
    COALESCE(NULLIF(TRIM(Customer_Segment), ''), 'Unknown')                         AS Customer_Segment,
    COALESCE(NULLIF(TRIM(Market), ''), 'Unknown')                                   AS Market,
    COALESCE(NULLIF(TRIM(Order_Region), ''), 'Unknown')                             AS Order_Region,
    COALESCE(NULLIF(TRIM([Type]), ''), 'Unknown')                                   AS [Type],
    COALESCE(NULLIF(TRIM(Shipping_Mode), ''), 'Unknown')                            AS Shipping_Mode,
    COALESCE(NULLIF(TRIM(Delivery_Status), ''), 'Unknown')                          AS Delivery_Status,
    COALESCE(NULLIF(TRIM(Order_Status), ''), 'Unknown')                             AS Order_Status,
    COALESCE(NULLIF(TRIM(Category_Name), ''), 'Unknown')                            AS Category_Name,

    -- Additive & Non-Additive Fact Metrics (Safe Numeric Casting)
    CAST(Order_Item_Quantity AS INT)                                                AS Order_Item_Quantity,
    COALESCE(TRY_CAST(Days_for_shipping_real AS DECIMAL(5,2)), 0.00)                AS Days_Shipping_Real,
    COALESCE(TRY_CAST(Days_for_shipment_scheduled AS DECIMAL(5,2)), 0.00)           AS Days_Shipment_Scheduled

FROM [staging].[stg_orders_raw]
WHERE Order_Item_Id IS NOT NULL
  AND Order_Id IS NOT NULL
  AND TRY_CAST(TRIM(order_date_DateOrders) AS DATETIME2) IS NOT NULL
  AND TRY_CAST(TRIM(shipping_date_DateOrders) AS DATETIME2) IS NOT NULL
  AND Order_Item_Quantity IS NOT NULL
  AND Order_Item_Quantity > 0;
GO


SELECT 
    (SELECT COUNT(*) FROM [staging].[stg_orders_raw])        AS Total_Raw_Records,
    (SELECT COUNT(*) FROM [staging].[vw_clean_orders])       AS Clean_Valid_Records,
    (SELECT COUNT(*) FROM [staging].[vw_quarantine_orders])  AS Quarantined_Records,
    (SELECT COUNT(DISTINCT Order_Item_ID) FROM [staging].[vw_clean_orders]) AS Distinct_Line_Items;