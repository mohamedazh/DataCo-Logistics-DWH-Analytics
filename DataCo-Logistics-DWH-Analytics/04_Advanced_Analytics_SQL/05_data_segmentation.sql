/* ===============================================================================
   PROJECT 2: ADVANCED SQL ANALYTICS PROJECT
   SCRIPT 05: BEHAVIORAL DATA SEGMENTATION (SLA TIERS & CUSTOMER LOYALTY)
   Layer:     Gold Presentation Layer (DataCo_Logistics_DW)
   
   BUSINESS QUESTION:
   "How are order line items distributed across SLA fulfillment delay tiers, 
    and how do active customers segment into loyalty tiers based on order 
    frequency and total units purchased?"
=============================================================================== */

USE [DataCo_Logistics_DW];
GO

-- 1. Logistics SLA Segmentation (Categorizing Fulfillment Delay Severity)
WITH SLA_Segments AS (
    SELECT 
        [Order_Item_ID],
        [Order_Item_Quantity],
        [Fulfillment_Delay_Days],
        CASE 
            WHEN [Fulfillment_Delay_Days] < 0  THEN '1. Early Delivery (< 0 Days)'
            WHEN [Fulfillment_Delay_Days] = 0  THEN '2. Exact On-Time (0 Days)'
            WHEN [Fulfillment_Delay_Days] = 1  THEN '3. Minor Delay (1 Day)'
            WHEN [Fulfillment_Delay_Days] >= 2 THEN '4. Severe Delay (2+ Days)'
            ELSE '5. Unknown SLA'
        END AS SLA_Tier
    FROM [gold].[vw_Fact_Order_Line_Item]
)
SELECT 
    SLA_Tier,
    COUNT([Order_Item_ID])                                                      AS Line_Item_Count,
    CAST(100.0 * COUNT([Order_Item_ID]) / SUM(COUNT([Order_Item_ID])) OVER () 
         AS DECIMAL(10,2))                                                      AS Pct_Of_Line_Items,
    SUM([Order_Item_Quantity])                                                  AS Total_Units,
    CAST(AVG([Fulfillment_Delay_Days]) AS DECIMAL(10,2))                        AS Avg_Delay_In_Tier
FROM SLA_Segments
GROUP BY SLA_Tier
ORDER BY SLA_Tier;

-- 2. Customer Loyalty Segmentation (Frequency & Volume Based)
WITH Customer_Metrics AS (
    SELECT 
        c.[Customer_SK],
        COUNT(DISTINCT f.[Order_ID])    AS Total_Orders,
        SUM(f.[Order_Item_Quantity])    AS Total_Units
    FROM [gold].[vw_Fact_Order_Line_Item] f
    INNER JOIN [gold].[vw_Dim_Customer] c 
        ON f.[Customer_SK] = c.[Customer_SK]
    WHERE c.[Customer_SK] > 0   -- Exclude Unknown customer member
    GROUP BY c.[Customer_SK]
),
Customer_Segments AS (
    SELECT 
        Customer_SK,
        Total_Orders,
        Total_Units,
        CASE 
            WHEN Total_Orders >= 5 AND Total_Units >= 25 THEN '1. VIP Champions (5+ Orders & 25+ Units)'
            WHEN Total_Orders >= 2                       THEN '2. Loyal Repeat Buyers (2-4 Orders)'
            ELSE '3. One-Time Buyers (1 Order)'
        END AS Loyalty_Tier
    FROM Customer_Metrics
)
SELECT 
    Loyalty_Tier,
    COUNT(Customer_SK)                                                          AS Customer_Count,
    CAST(100.0 * COUNT(Customer_SK) / SUM(COUNT(Customer_SK)) OVER () 
         AS DECIMAL(10,2))                                                      AS Pct_Of_Customers,
    SUM(Total_Orders)                                                           AS Segment_Total_Orders,
    SUM(Total_Units)                                                            AS Segment_Total_Units,
    CAST(AVG(Total_Orders * 1.0) AS DECIMAL(10,2))                              AS Avg_Orders_Per_Customer
FROM Customer_Segments
GROUP BY Loyalty_Tier
ORDER BY Loyalty_Tier;