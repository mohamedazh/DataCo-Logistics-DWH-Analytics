/* ===============================================================================
   STEP 04: CORE STAR SCHEMA DDL & DEFAULT UNKNOWN MEMBERS (-1)
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Creates the physical Star Schema tables in [core] (5 Dimensions + 
                1 Unified Single-Grain Fact Table), enforces referential integrity, 
                adds performance indexes, and seeds default (-1) Unknown records.
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. Drop Existing Core Objects Safely (Dependency-Aware Order)
IF OBJECT_ID('core.Fact_Order_Line_Item', 'U') IS NOT NULL DROP TABLE [core].[Fact_Order_Line_Item];
IF OBJECT_ID('core.Dim_Customer', 'U') IS NOT NULL DROP TABLE [core].[Dim_Customer];
IF OBJECT_ID('core.Dim_Geography', 'U') IS NOT NULL DROP TABLE [core].[Dim_Geography];
IF OBJECT_ID('core.Dim_Fulfillment_Status', 'U') IS NOT NULL DROP TABLE [core].[Dim_Fulfillment_Status];
IF OBJECT_ID('core.Dim_Category', 'U') IS NOT NULL DROP TABLE [core].[Dim_Category];
IF OBJECT_ID('core.Dim_Date', 'U') IS NOT NULL DROP TABLE [core].[Dim_Date];
GO

-- ===============================================================================
-- 2. CREATE DIMENSION TABLES
-- ===============================================================================

-- Dimension 1: Dim_Customer (SCD Type 1)
CREATE TABLE [core].[Dim_Customer] (
    [Customer_SK]       INT IDENTITY(1,1) NOT NULL,
    [Customer_ID]       VARCHAR(50)       NOT NULL,
    [Customer_Segment]  VARCHAR(50)       NOT NULL CONSTRAINT [DF_Dim_Customer_Segment] DEFAULT ('Unknown'),
    CONSTRAINT [PK_Dim_Customer] PRIMARY KEY CLUSTERED ([Customer_SK] ASC),
    CONSTRAINT [UQ_Dim_Customer_NK] UNIQUE NONCLUSTERED ([Customer_ID] ASC)
);

-- Dimension 2: Dim_Geography (SCD Type 1)
CREATE TABLE [core].[Dim_Geography] (
    [Geography_SK]      INT IDENTITY(1,1) NOT NULL,
    [Market]            VARCHAR(50)       NOT NULL CONSTRAINT [DF_Dim_Geography_Market] DEFAULT ('Unknown'),
    [Order_Region]      VARCHAR(50)       NOT NULL CONSTRAINT [DF_Dim_Geography_Region] DEFAULT ('Unknown'),
    CONSTRAINT [PK_Dim_Geography] PRIMARY KEY CLUSTERED ([Geography_SK] ASC),
    CONSTRAINT [UQ_Dim_Geography_NK] UNIQUE NONCLUSTERED ([Market] ASC, [Order_Region] ASC)
);

-- Dimension 3: Dim_Fulfillment_Status (Junk Dimension)
CREATE TABLE [core].[Dim_Fulfillment_Status] (
    [Fulfillment_Status_SK] INT IDENTITY(1,1) NOT NULL,
    [Type]                  VARCHAR(50)       NOT NULL CONSTRAINT [DF_Dim_Fulfillment_Type] DEFAULT ('Unknown'),
    [Shipping_Mode]         VARCHAR(50)       NOT NULL CONSTRAINT [DF_Dim_Fulfillment_Mode] DEFAULT ('Unknown'),
    [Delivery_Status]       VARCHAR(50)       NOT NULL CONSTRAINT [DF_Dim_Fulfillment_Delivery] DEFAULT ('Unknown'),
    [Order_Status]          VARCHAR(50)       NOT NULL CONSTRAINT [DF_Dim_Fulfillment_Order] DEFAULT ('Unknown'),
    CONSTRAINT [PK_Dim_Fulfillment_Status] PRIMARY KEY CLUSTERED ([Fulfillment_Status_SK] ASC),
    CONSTRAINT [UQ_Dim_Fulfillment_Status_NK] UNIQUE NONCLUSTERED ([Type] ASC, [Shipping_Mode] ASC, [Delivery_Status] ASC, [Order_Status] ASC)
);

-- Dimension 4: Dim_Category (SCD Type 1)
CREATE TABLE [core].[Dim_Category] (
    [Category_SK]       INT IDENTITY(1,1) NOT NULL,
    [Category_ID]       VARCHAR(50)       NOT NULL,
    [Category_Name]     VARCHAR(100)      NOT NULL CONSTRAINT [DF_Dim_Category_Name] DEFAULT ('Unknown'),
    CONSTRAINT [PK_Dim_Category] PRIMARY KEY CLUSTERED ([Category_SK] ASC),
    CONSTRAINT [UQ_Dim_Category_NK] UNIQUE NONCLUSTERED ([Category_ID] ASC)
);

-- Dimension 5: Dim_Date (Conformed Role-Playing Date Dimension - Smart Key YYYYMMDD)
CREATE TABLE [core].[Dim_Date] (
    [Date_SK]           INT         NOT NULL,
    [Full_Date]         DATE        NOT NULL,
    [Year]              INT         NOT NULL,
    [Quarter]           INT         NOT NULL,
    [Month]             INT         NOT NULL,
    [Month_Name]        VARCHAR(20) NOT NULL,
    [Day]               INT         NOT NULL,
    [Day_of_Week]       INT         NOT NULL,
    [Day_Name]          VARCHAR(20) NOT NULL,
    CONSTRAINT [PK_Dim_Date] PRIMARY KEY CLUSTERED ([Date_SK] ASC)
);
GO

-- ===============================================================================
-- 3. CREATE UNIFIED SINGLE-GRAIN FACT TABLE
-- ===============================================================================

CREATE TABLE [core].[Fact_Order_Line_Item] (
    [Order_Item_ID]             VARCHAR(50)   NOT NULL, -- Atomic Grain PK
    [Order_ID]                  VARCHAR(50)   NOT NULL, -- Degenerate Dimension (DD)
    [Customer_SK]               INT           NOT NULL,
    [Geography_SK]              INT           NOT NULL,
    [Category_SK]               INT           NOT NULL,
    [Fulfillment_Status_SK]     INT           NOT NULL,
    [Order_Date_SK]             INT           NOT NULL,
    [Ship_Date_SK]              INT           NOT NULL,
    [Order_Item_Quantity]       INT           NOT NULL CONSTRAINT [DF_Fact_Quantity] DEFAULT (0),
    [Days_Shipping_Real]        DECIMAL(5,2)  NOT NULL CONSTRAINT [DF_Fact_Days_Real] DEFAULT (0.00),
    [Days_Shipment_Scheduled]   DECIMAL(5,2)  NOT NULL CONSTRAINT [DF_Fact_Days_Sched] DEFAULT (0.00),
    [Fulfillment_Delay_Days]    AS CAST(([Days_Shipping_Real] - [Days_Shipment_Scheduled]) AS DECIMAL(5,2)) PERSISTED,
    [Line_Item_Count]           INT           NOT NULL CONSTRAINT [DF_Fact_Item_Count] DEFAULT (1),

    CONSTRAINT [PK_Fact_Order_Line_Item] PRIMARY KEY CLUSTERED ([Order_Item_ID] ASC),

    -- Foreign Key Constraints Enforcing Referential Integrity
    CONSTRAINT [FK_Fact_Dim_Customer]           FOREIGN KEY ([Customer_SK])           REFERENCES [core].[Dim_Customer] ([Customer_SK]),
    CONSTRAINT [FK_Fact_Dim_Geography]          FOREIGN KEY ([Geography_SK])          REFERENCES [core].[Dim_Geography] ([Geography_SK]),
    CONSTRAINT [FK_Fact_Dim_Category]           FOREIGN KEY ([Category_SK])           REFERENCES [core].[Dim_Category] ([Category_SK]),
    CONSTRAINT [FK_Fact_Dim_Fulfillment_Status] FOREIGN KEY ([Fulfillment_Status_SK]) REFERENCES [core].[Dim_Fulfillment_Status] ([Fulfillment_Status_SK]),
    CONSTRAINT [FK_Fact_Dim_Date_Order]         FOREIGN KEY ([Order_Date_SK])         REFERENCES [core].[Dim_Date] ([Date_SK]),
    CONSTRAINT [FK_Fact_Dim_Date_Ship]          FOREIGN KEY ([Ship_Date_SK])          REFERENCES [core].[Dim_Date] ([Date_SK])
);
GO

-- Nonclustered Indexes on Foreign Keys & Degenerate Dimension for Query Optimization
CREATE NONCLUSTERED INDEX [IX_Fact_Order_ID]              ON [core].[Fact_Order_Line_Item] ([Order_ID]);
CREATE NONCLUSTERED INDEX [IX_Fact_Customer_SK]           ON [core].[Fact_Order_Line_Item] ([Customer_SK]);
CREATE NONCLUSTERED INDEX [IX_Fact_Geography_SK]          ON [core].[Fact_Order_Line_Item] ([Geography_SK]);
CREATE NONCLUSTERED INDEX [IX_Fact_Category_SK]           ON [core].[Fact_Order_Line_Item] ([Category_SK]);
CREATE NONCLUSTERED INDEX [IX_Fact_Fulfillment_Status_SK] ON [core].[Fact_Order_Line_Item] ([Fulfillment_Status_SK]);
CREATE NONCLUSTERED INDEX [IX_Fact_Order_Date_SK]         ON [core].[Fact_Order_Line_Item] ([Order_Date_SK]);
CREATE NONCLUSTERED INDEX [IX_Fact_Ship_Date_SK]          ON [core].[Fact_Order_Line_Item] ([Ship_Date_SK]);
GO

-- ===============================================================================
-- 4. SEED DEFAULT UNKNOWN MEMBERS (-1) FOR ZERO-NULL FK POLICY
-- ===============================================================================

SET IDENTITY_INSERT [core].[Dim_Customer] ON;
INSERT INTO [core].[Dim_Customer] ([Customer_SK], [Customer_ID], [Customer_Segment])
VALUES (-1, '-1', 'Unknown');
SET IDENTITY_INSERT [core].[Dim_Customer] OFF;

SET IDENTITY_INSERT [core].[Dim_Geography] ON;
INSERT INTO [core].[Dim_Geography] ([Geography_SK], [Market], [Order_Region])
VALUES (-1, 'Unknown', 'Unknown');
SET IDENTITY_INSERT [core].[Dim_Geography] OFF;

SET IDENTITY_INSERT [core].[Dim_Fulfillment_Status] ON;
INSERT INTO [core].[Dim_Fulfillment_Status] ([Fulfillment_Status_SK], [Type], [Shipping_Mode], [Delivery_Status], [Order_Status])
VALUES (-1, 'Unknown', 'Unknown', 'Unknown', 'Unknown');
SET IDENTITY_INSERT [core].[Dim_Fulfillment_Status] OFF;

SET IDENTITY_INSERT [core].[Dim_Category] ON;
INSERT INTO [core].[Dim_Category] ([Category_SK], [Category_ID], [Category_Name])
VALUES (-1, '-1', 'Unknown');
SET IDENTITY_INSERT [core].[Dim_Category] OFF;

INSERT INTO [core].[Dim_Date] ([Date_SK], [Full_Date], [Year], [Quarter], [Month], [Month_Name], [Day], [Day_of_Week], [Day_Name])
VALUES (-1, '1900-01-01', 1900, 1, 1, 'Unknown', 1, 1, 'Unknown');
GO



SELECT 'core.Dim_Customer'           AS Table_Name, COUNT(*) AS Default_Record_Count FROM [core].[Dim_Customer] WHERE [Customer_SK] = -1
UNION ALL
SELECT 'core.Dim_Geography',          COUNT(*) FROM [core].[Dim_Geography] WHERE [Geography_SK] = -1
UNION ALL
SELECT 'core.Dim_Fulfillment_Status', COUNT(*) FROM [core].[Dim_Fulfillment_Status] WHERE [Fulfillment_Status_SK] = -1
UNION ALL
SELECT 'core.Dim_Category',           COUNT(*) FROM [core].[Dim_Category] WHERE [Category_SK] = -1
UNION ALL
SELECT 'core.Dim_Date',               COUNT(*) FROM [core].[Dim_Date] WHERE [Date_SK] = -1
UNION ALL
SELECT 'core.Fact_Order_Line_Item',   COUNT(*) FROM [core].[Fact_Order_Line_Item];