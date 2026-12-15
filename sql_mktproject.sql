-- Marketing Analytics Project SQL Script
-- Author: Julisa
-- Description: Completed workflow for cleaning, analyzing, 
-- and categorizing customer, product, engagement, and journey data
-- =========================================

-- 1. Customer Geography
-- I joined the customers table with geography to enrich each customer
-- record with their country and city information for segmentation analysis.
SELECT 
    c.CustomerID,
    c.CustomerName,
    c.Email,
    c.Gender,
    c.Age,
    g.Country,
    g.City
FROM 
    dbo.customers AS c
LEFT JOIN
    dbo.geography g
ON 
    c.GeographyID = g.GeographyID;

-- 2. Product Categorization
-- I categorized products into Low, Medium, and High price ranges
-- to analyze sales and customer preferences by product tier.
SELECT 
    ProductID,
    ProductName,
    Price,
    CASE
        WHEN Price < 50 THEN 'Low'
        WHEN Price BETWEEN 50 AND 200 THEN 'Medium'
        ELSE 'High'
    END AS PriceCategory
FROM 
    dbo.products;

-- 3. Engagement Data Cleaning
-- I standardized ContentType, split combined Views-Clicks columns,
-- formatted dates, and filtered out irrelevant content like newsletters
-- to prepare the data for analysis.
SELECT 
    EngagementID,
    ContentID,
    CampaignID,
    ProductID,
    UPPER(REPLACE(ContentType, 'Socialmedia', 'Social Media')) AS ContentType,
    LEFT(ViewsClicksCombined, CHARINDEX('-', ViewsClicksCombined) - 1) AS Views,
    RIGHT(ViewsClicksCombined, LEN(ViewsClicksCombined) - CHARINDEX('-', ViewsClicksCombined)) AS Clicks,
    Likes,
    FORMAT(CONVERT(DATE, EngagementDate), 'dd.MM.yyyy') AS EngagementDate
FROM 
    dbo.engagement_data
WHERE 
    ContentType != 'Newsletter';

-- 4. Customer Reviews Cleaning
-- I cleaned up ReviewText by removing extra spaces to standardize 
-- the data for further sentiment analysis.
SELECT  
    ReviewID,
    CustomerID,
    ProductID,
    ReviewDate,
    Rating,
    REPLACE(ReviewText, '  ', ' ') AS ReviewText
FROM 
    dbo.customer_reviews;

-- 5. Customer Journey Deduplication
-- I identified duplicate records, removed them, and filled missing durations 
-- with the average duration per day to ensure accurate analysis.
WITH DuplicateRecords AS (
    SELECT 
        JourneyID,
        CustomerID,
        ProductID,
        VisitDate,
        Stage,
        Action,
        Duration,
        ROW_NUMBER() OVER (
            PARTITION BY CustomerID, ProductID, VisitDate, Stage, Action
            ORDER BY JourneyID
        ) AS row_num
    FROM 
        dbo.customer_journey
)
-- Optional: view duplicates to verify cleaning
SELECT *
FROM DuplicateRecords
ORDER BY JourneyID;

-- Final cleaned customer journey data with duplicates removed
SELECT 
    JourneyID,
    CustomerID,
    ProductID,
    VisitDate,
    Stage,
    Action,
    COALESCE(Duration, avg_duration) AS Duration
FROM 
(
    SELECT 
        JourneyID,
        CustomerID,
        ProductID,
        VisitDate,
        UPPER(Stage) AS Stage,
        Action,
        Duration,
        AVG(Duration) OVER (PARTITION BY VisitDate) AS avg_duration,
        ROW_NUMBER() OVER (
            PARTITION BY CustomerID, ProductID, VisitDate, UPPER(Stage), Action
            ORDER BY JourneyID
        ) AS row_num
    FROM 
        dbo.customer_journey
) AS subquery
WHERE 
    row_num = 1;