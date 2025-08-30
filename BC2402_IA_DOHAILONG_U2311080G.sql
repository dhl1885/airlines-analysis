#QUESTION 1:
SELECT COUNT(DISTINCT(KFlyerID)) AS total_customers  
FROM customertbl;  

#QUESTION 2:
SELECT DISTINCT TRIM(LOWER(MembershipType)) AS StandardizedMembershipType  
FROM customerTBL; 

#QUESTION 3:
SELECT 
    TRIM(LOWER(MembershipType)) AS StandardizedMembershipType, 
    COUNT(DISTINCT KFlyerID) AS CustomerCount  
FROM 
    customerTBL  
GROUP BY 
    StandardizedMembershipType;  

#QUESTION 4:
SELECT 
    TRIM(LOWER(p.GeneralLoc)) AS GeneralLocation,  
    TRIM(LOWER(c.MembershipType)) AS StandardizedMembershipType,  
    COUNT(DISTINCT c.KFlyerID) AS TotalCustomers, 
    SUM(CASE WHEN LOWER(TRIM(c.CustGen)) = 'female' THEN 1 ELSE 0 END) AS FemaleCustomers, 
    SUM(CASE WHEN LOWER(TRIM(c.CustGen)) = 'male' THEN 1 ELSE 0 END) AS MaleCustomers #Count female and male customers specifically:
FROM 
    customerTBL c  
JOIN 
    postalsectTBL p ON c.PostalSect = p.PostalSect 
GROUP BY 
    GeneralLocation, StandardizedMembershipType; 

#QUESTION 5:
SELECT 
    TRIM(LOWER(p.GeneralLoc)) AS GeneralLocation, 
    TRIM(LOWER(c.MembershipType)) AS StandardizedMembershipType,
    COUNT(DISTINCT c.KFlyerID) AS CustomersSince2000
FROM 
    customerTBL c  
JOIN 
    postalsectTBL p ON c.PostalSect = p.PostalSect
WHERE 
    c.MemeberSince_y = 2000  -- Filters the data to include only customers who have been members since the year 2000
GROUP BY 
    GeneralLocation, StandardizedMembershipType;

#QUESTION 6:
SELECT 
    TRIM(LOWER(c.MembershipType)) AS StandardizedMembershipType, 
    SUM(CAST(TRIM(d.Dist) AS UNSIGNED)) AS TotalTripDistance
FROM 
    customerTBL c  
JOIN 
    tripsTBL t ON c.KFlyerID = t.KFlyerID 
JOIN 
    destTBL d ON t.RouteID = d.DestID 
WHERE 
    t.Trip_y BETWEEN 2020 AND 2022 
GROUP BY 
    StandardizedMembershipType;

#QUESTION 7:
WITH TravelerSummary AS (  # Defines a Common Table Expression (CTE) named TravelerSummary
    SELECT 
        t.KFlyerID,  
        d.AirCode, 
        CASE 
            WHEN t.Trip_m IN (7, 8, 11, 12) THEN 'Holiday'  # Determines if the month of the trip is a holiday month (July, August, November, December)
            ELSE 'Non-Holiday'  # Classifies all other months as 'Non-Holiday'
        END AS HolidayType,  
        COUNT(*) AS TripAmt,  
        SUM(CAST(TRIM(d.Dist) AS UNSIGNED)) AS TotalDist  
    FROM 
        tripsTBL t  
    LEFT JOIN 
        destTBL d ON t.RouteID = d.DestID  
    WHERE 
        t.Outbound = 1  -- Filters the results to only include outbound trips
        AND d.AirCode NOT LIKE '%LGW%'  -- Excludes trips to LGW (London Gatwick)
        AND d.AirCode NOT LIKE '%MAN%'  -- Excludes trips to MAN (Manchester)
        AND d.AirCode NOT LIKE '%NRT%'  -- Excludes trips to NRT (Tokyo Narita)
    GROUP BY 
        t.KFlyerID, d.AirCode, HolidayType 
),
RankedSummary AS (  # Defines a second CTE named RankedSummary to rank travelers
    SELECT 
        KFlyerID,  
        AirCode,  
        TripAmt,  
        TotalDist,  
        HolidayType,  
        ROW_NUMBER() OVER (  
            PARTITION BY HolidayType  # Groups results by holiday type for ranking purposes
            ORDER BY TotalDist DESC  
        ) AS RankNumber  
    FROM 
        TravelerSummary  
)
SELECT 
    KFlyerID,  
    AirCode,  
    TripAmt,  
    TotalDist,  
    HolidayType  
FROM 
    RankedSummary  
WHERE 
    RankNumber <= 2 
ORDER BY 
    CASE WHEN HolidayType = 'Holiday' THEN 1 ELSE 2 END, 
    RankNumber; 


#QUESTION 8:
WITH Filtered AS (  -- Define a Common Table Expression (CTE) named 'Filtered'
    SELECT
        f.UserID,  
        TRIM(c.MembershipType) AS CleanedMembershipType,  
        COUNT(*) AS SustainedConversationCount  
    FROM
        customertbl c  
    LEFT JOIN
        fulllogtbl f ON TRIM(c.KFlyerID) = TRIM(f.UserID)  
    WHERE
        f.UserID IS NOT NULL  
        AND f.UserID != '10000'  -- Exclude chatbot records
        AND CAST(REGEXP_SUBSTR(f.Date_y, '[0-9]+') AS UNSIGNED) != 0  -- Exclude faulty year input
    GROUP BY
        f.UserID,  
        TRIM(c.MembershipType),  
        CAST(REGEXP_SUBSTR(f.Date_d, '[0-9]+') AS UNSIGNED),  
        CAST(REGEXP_SUBSTR(f.Date_m, '[0-9]+') AS UNSIGNED),  
        CAST(REGEXP_SUBSTR(f.Date_y, '[0-9]+') AS UNSIGNED)  -- Some columns contain unwanted characters, cast() function is used here to extract the relevant numbers only
    HAVING
        COUNT(*) > 1  -- Only include groups where the count of rows is greater than 1, indicating sustained conversations
)
SELECT
    CleanedMembershipType AS MembershipType,  
    COUNT(CleanedMembershipType) AS SustainedConversationCount  
FROM
    Filtered  
GROUP BY
    CleanedMembershipType; 


#QUESTION 9:
WITH EmotionAverages AS (  -- Create a CTE to calculate average emotional metrics by UserID --
    SELECT 
        UserID,  # Select the UserID for grouping
        AVG(CAST(TRIM(Joy) AS DECIMAL(10, 5))) AS AvgJoy,  
        AVG(CAST(TRIM(Anger) AS DECIMAL(10, 5))) AS AvgAnger,  
        AVG(CAST(TRIM(Disgust) AS DECIMAL(10, 5))) AS AvgDisgust,  
        AVG(CAST(TRIM(Fear) AS DECIMAL(10, 5))) AS AvgFear, 
        AVG(CAST(TRIM(Sadness) AS DECIMAL(10, 5))) AS AvgSadness,  
        AVG(CAST(TRIM(Sentimentality) AS DECIMAL(10, 5))) AS AvgSentimentality,  
        AVG(CAST(TRIM(Confusion) AS DECIMAL(10, 5))) AS AvgConfusion  
    FROM 
        fulllogTBL 
    WHERE 
        UserID IS NOT NULL  
    GROUP BY 
        UserID  
),
ModifiedMiles AS (  -- Create another CTE to calculate modified miles for each KFlyerID --
    SELECT 
        t.KFlyerID,  
        SUM(CAST(d.Dist AS UNSIGNED) * t.EliteMilesMod) AS ModifiedMiles  
    FROM 
        tripsTBL t  
    JOIN 
        destTBL d ON t.RouteID = d.DestID  
    WHERE 
        d.Dist IS NOT NULL  
    GROUP BY 
        t.KFlyerID  
),
CombinedData AS (  -- Create a CTE to combine the averages with modified miles --
    SELECT 
        ea.UserID,  
        mm.KFlyerID,  
        mm.ModifiedMiles,  
        ea.AvgJoy,  
        ea.AvgAnger,  
        ea.AvgDisgust,  
        ea.AvgFear,  
        ea.AvgSadness,  
        ea.AvgSentimentality,  
        ea.AvgConfusion 
    FROM 
        EmotionAverages ea  
    JOIN 
        ModifiedMiles mm ON TRIM(ea.UserID) = TRIM(mm.KFlyerID) 
),
EmotionalMetrics AS (  -- Create a CTE to calculate emotional metrics --
    SELECT 
        UserID,  
        ModifiedMiles,  
        AvgJoy AS PositiveEmotions,  
        (AvgAnger + AvgDisgust + AvgFear + AvgSadness) / 4 AS NegativeEmotions,  
        AvgSentimentality,  
        AvgConfusion  
    FROM 
        CombinedData  
),
EmotionRatios AS (  -- Create a CTE to calculate ratios of emotions --
    SELECT 
        UserID,  
        LOG(PositiveEmotions) / LOG(ModifiedMiles) AS PositiveEmotionsRatio, 
        LOG(NegativeEmotions) / LOG(ModifiedMiles) AS NegativeEmotionsRatio,  
        LOG(AvgSentimentality) / LOG(ModifiedMiles) AS SentimentalityRatio,  
        LOG(AvgConfusion) / LOG(ModifiedMiles) AS ConfusionRatio  
    FROM 
        EmotionalMetrics  
    WHERE 
        ModifiedMiles > 0  
),
ClassifiedCustomers AS (  -- Classify customers based on dominant emotion ratios --
    SELECT 
        UserID,  
        CASE  # Use CASE statement to categorize customers based on their emotion ratios
            WHEN PositiveEmotionsRatio > NegativeEmotionsRatio 
                 AND PositiveEmotionsRatio > SentimentalityRatio 
                 AND PositiveEmotionsRatio > ConfusionRatio THEN 'Happy Customers'
            WHEN NegativeEmotionsRatio > PositiveEmotionsRatio 
                 AND NegativeEmotionsRatio > SentimentalityRatio 
                 AND NegativeEmotionsRatio > ConfusionRatio THEN 'Upset Customers'
            WHEN SentimentalityRatio > PositiveEmotionsRatio 
                 AND SentimentalityRatio > NegativeEmotionsRatio 
                 AND SentimentalityRatio > ConfusionRatio THEN 'Sentimental Customers'
            WHEN ConfusionRatio > PositiveEmotionsRatio 
                 AND ConfusionRatio > NegativeEmotionsRatio 
                 AND ConfusionRatio > SentimentalityRatio THEN 'Confused Customers'
            ELSE 'Unclassified'  
        END AS CustomerType  
    FROM 
        EmotionRatios  
)
-- Aggregate customer types and ensure all types are represented --
SELECT 
    CustomerTypeList.CustomerType,  
    COALESCE(COUNT(cc.CustomerType), 0) AS CustomerCount 
FROM (
    -- Create a fixed list of all possible customer types
    SELECT 'Happy Customers' AS CustomerType
    UNION ALL
    SELECT 'Upset Customers'
    UNION ALL
    SELECT 'Sentimental Customers'
    UNION ALL
    SELECT 'Confused Customers'
) AS CustomerTypeList  
LEFT JOIN ClassifiedCustomers cc 
    ON CustomerTypeList.CustomerType = cc.CustomerType  
GROUP BY 
    CustomerTypeList.CustomerType  
ORDER BY 
    CustomerCount DESC;  


#QUESTION 10:
WITH SoundexData AS (
    -- Generate Soundex strings for each Content entry --
    SELECT 
        ChatID,  -- Assuming ChatID is a unique identifier for each record
        TRIM(Content) AS CleanedContent,  
        SOUNDEX(TRIM(Content)) AS FullSoundexCode  
    FROM 
        fulllogTBL  
    WHERE 
        Content IS NOT NULL  
),
MostFrequentSoundex AS (
    -- Find the most frequent Soundex substring (last 4 characters) --
    SELECT 
        SoundexSubstring  
    FROM (
        SELECT 
            RIGHT(SOUNDEX(TRIM(Content)), 4) AS SoundexSubstring  -- Extract the last 4 characters of the Soundex code
        FROM 
            fulllogTBL
        WHERE 
            Content IS NOT NULL
    ) AS Substrings
    GROUP BY 
        SoundexSubstring  
    ORDER BY 
        COUNT(*) DESC  
    LIMIT 1  
)

-- Retrieve all records where the FullSoundexCode contains the most frequent substring --
SELECT 
    sd.*,  
    mfs.SoundexSubstring  
FROM 
    SoundexData sd  
JOIN 
    MostFrequentSoundex mfs  
    ON sd.FullSoundexCode LIKE CONCAT('%', mfs.SoundexSubstring, '%')  -- Match anywhere in the FullSoundexCode
ORDER BY 
    sd.ChatID;  
