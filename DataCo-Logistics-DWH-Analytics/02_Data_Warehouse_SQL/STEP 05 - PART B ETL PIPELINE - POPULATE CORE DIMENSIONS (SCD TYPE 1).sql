/* ===============================================================================
   STEP 05 - PART B: ETL PIPELINE - POPULATE CORE DIMENSIONS (SCD TYPE 1)
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Extracts distinct, clean domain members from [staging].[vw_clean_orders]
                and loads them into [Dim_Customer], [Dim_Geography], 
                [Dim_Fulfillment_Status], and [Dim_Category] while preserving 
                default (-1) Unknown records and enforcing natural key uniqueness.
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

SET NOCOUNT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- 1. Populate Dim_Customer (SCD Type 1 - Deterministic per Customer_ID)
    INSERT INTO [core].[Dim_Customer] ([Customer_ID], [Customer_Segment])
    SELECT 
        src.[Customer_ID],
        MAX(src.[Customer_Segment]) AS [Customer_Segment]
    FROM [staging].[vw_clean_orders] src
    WHERE src.[Customer_ID] <> '-1'
      AND NOT EXISTS (
          SELECT 1 
          FROM [core].[Dim_Customer] tgt 
          WHERE tgt.[Customer_ID] = src.[Customer_ID]
      )
    GROUP BY src.[Customer_ID];

    -- 2. Populate Dim_Geography (SCD Type 1 - Composite Natural Key: Market + Order_Region)
    INSERT INTO [core].[Dim_Geography] ([Market], [Order_Region])
    SELECT DISTINCT
        src.[Market],
        src.[Order_Region]
    FROM [staging].[vw_clean_orders] src
    WHERE NOT (src.[Market] = 'Unknown' AND src.[Order_Region] = 'Unknown')
      AND NOT EXISTS (
          SELECT 1 
          FROM [core].[Dim_Geography] tgt 
          WHERE tgt.[Market] = src.[Market] 
            AND tgt.[Order_Region] = src.[Order_Region]
      );

    -- 3. Populate Dim_Fulfillment_Status (Junk Dimension - 4-Attribute Combination)
    INSERT INTO [core].[Dim_Fulfillment_Status] ([Type], [Shipping_Mode], [Delivery_Status], [Order_Status])
    SELECT DISTINCT
        src.[Type],
        src.[Shipping_Mode],
        src.[Delivery_Status],
        src.[Order_Status]
    FROM [staging].[vw_clean_orders] src
    WHERE NOT (
            src.[Type] = 'Unknown' 
        AND src.[Shipping_Mode] = 'Unknown' 
        AND src.[Delivery_Status] = 'Unknown' 
        AND src.[Order_Status] = 'Unknown'
    )
      AND NOT EXISTS (
          SELECT 1 
          FROM [core].[Dim_Fulfillment_Status] tgt 
          WHERE tgt.[Type] = src.[Type]
            AND tgt.[Shipping_Mode] = src.[Shipping_Mode]
            AND tgt.[Delivery_Status] = src.[Delivery_Status]
            AND tgt.[Order_Status] = src.[Order_Status]
      );

    -- 4. Populate Dim_Category (SCD Type 1 - Deterministic per Category_ID)
    INSERT INTO [core].[Dim_Category] ([Category_ID], [Category_Name])
    SELECT 
        src.[Category_ID],
        MAX(src.[Category_Name]) AS [Category_Name]
    FROM [staging].[vw_clean_orders] src
    WHERE src.[Category_ID] <> '-1'
      AND NOT EXISTS (
          SELECT 1 
          FROM [core].[Dim_Category] tgt 
          WHERE tgt.[Category_ID] = src.[Category_ID]
      )
    GROUP BY src.[Category_ID];

    COMMIT TRANSACTION;
    PRINT 'Part 5B Completed: All 4 descriptive dimensions populated successfully.';

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO


SELECT 'core.Dim_Customer'           AS Dimension_Table, COUNT(*) AS Total_Rows, SUM(CASE WHEN Customer_SK = -1 THEN 1 ELSE 0 END) AS Default_Row FROM [core].[Dim_Customer]
UNION ALL
SELECT 'core.Dim_Geography',          COUNT(*), SUM(CASE WHEN Geography_SK = -1 THEN 1 ELSE 0 END) FROM [core].[Dim_Geography]
UNION ALL
SELECT 'core.Dim_Fulfillment_Status', COUNT(*), SUM(CASE WHEN Fulfillment_Status_SK = -1 THEN 1 ELSE 0 END) FROM [core].[Dim_Fulfillment_Status]
UNION ALL
SELECT 'core.Dim_Category',           COUNT(*), SUM(CASE WHEN Category_SK = -1 THEN 1 ELSE 0 END) FROM [core].[Dim_Category];