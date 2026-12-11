/* ===============================================================================
   STEP 01: DATABASE & ARCHITECTURE SCHEMAS INITIALIZATION
   System:      DataCo Enterprise Logistics & Supply Chain Analytics Warehouse
   Spec ID:     EDW-LOG-KMB-SPEC-V4.1-SINGLE-GRAIN
   Description: Initializes the target Data Warehouse database with optimized 
                recovery settings and establishes the three-tier schema architecture
                (staging, core, gold) enforcing strict separation of concerns.
=============================================================================== */

USE master;
GO

-- 1. Create Database Safely (Idempotent Check)
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'DataCo_Logistics_DW')
BEGIN
    CREATE DATABASE [DataCo_Logistics_DW];
    PRINT 'Database [DataCo_Logistics_DW] created successfully.';
END
ELSE
BEGIN
    PRINT 'Database [DataCo_Logistics_DW] already exists. Skipping creation.';
END;
GO

-- 2. Configure Optimal DW Settings (Performance & Log Management)
ALTER DATABASE [DataCo_Logistics_DW] SET RECOVERY SIMPLE;
ALTER DATABASE [DataCo_Logistics_DW] SET AUTO_UPDATE_STATISTICS ON;
ALTER DATABASE [DataCo_Logistics_DW] SET AUTO_CREATE_STATISTICS ON;
GO

USE [DataCo_Logistics_DW];
GO

-- 3. Initialize Tiered Architecture Schemas (Dynamic SQL required for CREATE SCHEMA)
-- Tier 1: Staging Layer (Raw ingestion, data profiling, and cleansing)
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = N'staging')
BEGIN
    EXEC('CREATE SCHEMA [staging] AUTHORIZATION [dbo];');
    PRINT 'Schema [staging] created successfully.';
END;
GO

-- Tier 2: Core Layer (Kimball Single-Grain Star Schema & Surrogate Key Storage)
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = N'core')
BEGIN
    EXEC('CREATE SCHEMA [core] AUTHORIZATION [dbo];');
    PRINT 'Schema [core] created successfully.';
END;
GO

-- Tier 3: Gold Layer (Semantic Consumption Views & Business Filtering)
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = N'gold')
BEGIN
    EXEC('CREATE SCHEMA [gold] AUTHORIZATION [dbo];');
    PRINT 'Schema [gold] created successfully.';
END;
GO