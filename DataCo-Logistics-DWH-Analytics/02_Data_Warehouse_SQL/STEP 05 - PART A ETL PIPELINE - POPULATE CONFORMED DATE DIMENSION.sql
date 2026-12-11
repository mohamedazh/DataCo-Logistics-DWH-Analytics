/* ===============================================================================
   STEP 05 - PART A: ETL PIPELINE - POPULATE CONFORMED DATE DIMENSION
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Dynamically determines the min/max date boundaries from clean 
                staging data and populates [core].[Dim_Date] with a contiguous 
                calendar using Smart Integer Surrogate Keys (YYYYMMDD).
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

SET NOCOUNT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- 1. Dynamically detect full year boundaries from clean staging dates
    DECLARE @StartDate DATE;
    DECLARE @EndDate   DATE;

    SELECT 
        @StartDate = DATEFROMPARTS(YEAR(MIN(Min_Dt)), 1, 1),
        @EndDate   = DATEFROMPARTS(YEAR(MAX(Max_Dt)), 12, 31)
    FROM (
        SELECT MIN(Order_Date) AS Min_Dt, MAX(Order_Date) AS Max_Dt FROM [staging].[vw_clean_orders]
        UNION ALL
        SELECT MIN(Ship_Date)  AS Min_Dt, MAX(Ship_Date)  AS Max_Dt FROM [staging].[vw_clean_orders]
    ) AS DateBounds;

    -- 2. Generate contiguous calendar dates and insert safely (Idempotent)
    DECLARE @CurrentDate DATE = @StartDate;

    WHILE @CurrentDate <= @EndDate
    BEGIN
        DECLARE @DateSK INT = CAST(CONVERT(VARCHAR(8), @CurrentDate, 112) AS INT);

        IF NOT EXISTS (SELECT 1 FROM [core].[Dim_Date] WHERE [Date_SK] = @DateSK)
        BEGIN
            INSERT INTO [core].[Dim_Date] (
                [Date_SK],
                [Full_Date],
                [Year],
                [Quarter],
                [Month],
                [Month_Name],
                [Day],
                [Day_of_Week],
                [Day_Name]
            )
            VALUES (
                @DateSK,
                @CurrentDate,
                YEAR(@CurrentDate),
                DATEPART(QUARTER, @CurrentDate),
                MONTH(@CurrentDate),
                DATENAME(MONTH, @CurrentDate),
                DAY(@CurrentDate),
                DATEPART(WEEKDAY, @CurrentDate),
                DATENAME(WEEKDAY, @CurrentDate)
            );
        END;

        SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
    END;

    COMMIT TRANSACTION;
    PRINT 'Part 5A Completed: [core].[Dim_Date] populated successfully from ' 
          + CAST(@StartDate AS VARCHAR(10)) + ' to ' + CAST(@EndDate AS VARCHAR(10)) + '.';

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

SELECT 
    COUNT(*)                                       AS Total_Rows_Including_Default,
    SUM(CASE WHEN [Date_SK] = -1 THEN 1 ELSE 0 END) AS Default_Unknown_Record,
    MIN(CASE WHEN [Date_SK] <> -1 THEN [Full_Date] END) AS Calendar_Start_Date,
    MAX(CASE WHEN [Date_SK] <> -1 THEN [Full_Date] END) AS Calendar_End_Date
FROM [core].[Dim_Date];