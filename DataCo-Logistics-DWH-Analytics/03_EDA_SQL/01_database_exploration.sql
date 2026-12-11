/* ===============================================================================
   PROJECT 1: SQL EXPLORATORY DATA ANALYSIS (EDA)
   STEP 01:   DATABASE & METADATA EXPLORATION
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. استعراض جميع الكائنات (العروض) المتاحة في مخطط gold
SELECT 
    TABLE_SCHEMA        AS Schema_Name,
    TABLE_NAME          AS Object_Name,
    TABLE_TYPE          AS Object_Type
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'gold'
ORDER BY TABLE_TYPE, TABLE_NAME;

-- 2. فحص جميع الأعمدة وأنواع بياناتها في عروض طبقة gold
SELECT 
    TABLE_NAME          AS View_Name,
    ORDINAL_POSITION    AS Column_Order,
    COLUMN_NAME         AS Column_Name,
    DATA_TYPE           AS Data_Type,
    IS_NULLABLE         AS Is_Nullable
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'gold'
ORDER BY TABLE_NAME, ORDINAL_POSITION;