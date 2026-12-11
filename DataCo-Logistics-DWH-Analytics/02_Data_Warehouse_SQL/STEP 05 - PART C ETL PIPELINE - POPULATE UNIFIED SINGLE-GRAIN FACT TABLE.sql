/* ===============================================================================
   STEP 05 - PART C: ETL PIPELINE - POPULATE UNIFIED SINGLE-GRAIN FACT TABLE
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Loads atomic order line items from [staging].[vw_clean_orders] into 
                [core].[Fact_Order_Line_Item] using Surrogate Key lookups, enforcing 
                the Zero-NULL FK Policy (-1 fallback) and atomic grain uniqueness.
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

SET NOCOUNT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO [core].[Fact_Order_Line_Item] (
        [Order_Item_ID],
        [Order_ID],
        [Customer_SK],
        [Geography_SK],
        [Category_SK],
        [Fulfillment_Status_SK],
        [Order_Date_SK],
        [Ship_Date_SK],
        [Order_Item_Quantity],
        [Days_Shipping_Real],
        [Days_Shipment_Scheduled],
        [Line_Item_Count]
    )
    SELECT 
        src.[Order_Item_ID],
        src.[Order_ID],

        -- Surrogate Key Lookups with Zero-NULL (-1) Fallback
        ISNULL(dc.[Customer_SK], -1)            AS [Customer_SK],
        ISNULL(dg.[Geography_SK], -1)           AS [Geography_SK],
        ISNULL(dcat.[Category_SK], -1)          AS [Category_SK],
        ISNULL(dfs.[Fulfillment_Status_SK], -1) AS [Fulfillment_Status_SK],

        -- Role-Playing Date Smart Key Lookups with Zero-NULL (-1) Fallback
        ISNULL(dd_ord.[Date_SK], -1)            AS [Order_Date_SK],
        ISNULL(dd_shp.[Date_SK], -1)            AS [Ship_Date_SK],

        -- Additive & Non-Additive Fact Metrics (Fulfillment_Delay_Days is auto-computed)
        src.[Order_Item_Quantity],
        src.[Days_Shipping_Real],
        src.[Days_Shipment_Scheduled],
        1                                       AS [Line_Item_Count]

    FROM [staging].[vw_clean_orders] src

    -- Lookup 1: Dim_Customer
    LEFT JOIN [core].[Dim_Customer] dc 
        ON src.[Customer_ID] = dc.[Customer_ID]

    -- Lookup 2: Dim_Geography
    LEFT JOIN [core].[Dim_Geography] dg 
        ON src.[Market]       = dg.[Market] 
       AND src.[Order_Region] = dg.[Order_Region]

    -- Lookup 3: Dim_Category
    LEFT JOIN [core].[Dim_Category] dcat 
        ON src.[Category_ID] = dcat.[Category_ID]

    -- Lookup 4: Dim_Fulfillment_Status (Junk Dimension)
    LEFT JOIN [core].[Dim_Fulfillment_Status] dfs 
        ON src.[Type]            = dfs.[Type]
       AND src.[Shipping_Mode]   = dfs.[Shipping_Mode]
       AND src.[Delivery_Status] = dfs.[Delivery_Status]
       AND src.[Order_Status]    = dfs.[Order_Status]

    -- Lookup 5: Dim_Date (Order Date Role)
    LEFT JOIN [core].[Dim_Date] dd_ord 
        ON CAST(CONVERT(VARCHAR(8), src.[Order_Date], 112) AS INT) = dd_ord.[Date_SK]

    -- Lookup 6: Dim_Date (Ship Date Role)
    LEFT JOIN [core].[Dim_Date] dd_shp 
        ON CAST(CONVERT(VARCHAR(8), src.[Ship_Date], 112) AS INT) = dd_shp.[Date_SK]

    -- Idempotency Guard: Prevent duplicate line-item insertion
    WHERE NOT EXISTS (
        SELECT 1 
        FROM [core].[Fact_Order_Line_Item] tgt 
        WHERE tgt.[Order_Item_ID] = src.[Order_Item_ID]
    );

    COMMIT TRANSACTION;
    PRINT 'Part 5C Completed: [core].[Fact_Order_Line_Item] loaded successfully.';

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO


SELECT 
    COUNT(*)                                                              AS Total_Fact_Rows,
    SUM([Line_Item_Count])                                                AS Total_Line_Item_Count,
    COUNT(DISTINCT [Order_ID])                                            AS Distinct_Orders,
    SUM(CASE WHEN [Customer_SK]           = -1 THEN 1 ELSE 0 END)         AS Unmatched_Customers,
    SUM(CASE WHEN [Geography_SK]          = -1 THEN 1 ELSE 0 END)         AS Unmatched_Geographies,
    SUM(CASE WHEN [Category_SK]           = -1 THEN 1 ELSE 0 END)         AS Unmatched_Categories,
    SUM(CASE WHEN [Fulfillment_Status_SK] = -1 THEN 1 ELSE 0 END)         AS Unmatched_Statuses,
    SUM(CASE WHEN [Order_Date_SK]         = -1 THEN 1 ELSE 0 END)         AS Unmatched_Order_Dates,
    SUM(CASE WHEN [Ship_Date_SK]          = -1 THEN 1 ELSE 0 END)         AS Unmatched_Ship_Dates
FROM [core].[Fact_Order_Line_Item];