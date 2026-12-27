-- Run CREATE TABLE stg_campaigns, then import marketing_campaign_dataset.csv
-- into it (Header on) before running the rest.



CREATE TABLE stg_campaigns (
  campaign_id INT, company TEXT, campaign_type TEXT, target_audience TEXT, duration TEXT,
  channel_used TEXT, conversion_rate NUMERIC, acquisition_cost TEXT, roi NUMERIC,
  location TEXT, language TEXT, clicks INT, impressions INT, engagement_score INT,
  customer_segment TEXT, campaign_date DATE);



CREATE TABLE marketing_campaigns AS
SELECT campaign_id, TRIM(company) AS company, TRIM(campaign_type) AS campaign_type,
  TRIM(target_audience) AS target_audience,
  SPLIT_PART(duration,' ',1)::INT AS duration_days,
  TRIM(channel_used) AS channel_used, conversion_rate,
  REPLACE(REPLACE(acquisition_cost,'$',''),',','')::NUMERIC(12,2) AS acquisition_cost,
  roi, TRIM(location) AS location, TRIM(language) AS language,
  clicks, impressions, engagement_score, TRIM(customer_segment) AS customer_segment, campaign_date
FROM stg_campaigns;

ALTER TABLE marketing_campaigns ADD PRIMARY KEY (campaign_id);

-- Calculated metrics
CREATE VIEW v_campaigns AS
SELECT *, clicks::NUMERIC / NULLIF(impressions,0) AS ctr,
  acquisition_cost / NULLIF(clicks,0) AS cpc,
  clicks * conversion_rate AS est_conversions
FROM marketing_campaigns;

-- 3. VALIDATION
SELECT COUNT(*) AS total_rows FROM marketing_campaigns;
SELECT campaign_id, COUNT(*) FROM stg_campaigns GROUP BY campaign_id HAVING COUNT(*) > 1;
SELECT COUNT(*) AS rows_with_missing FROM stg_campaigns s WHERE NOT (s IS NOT NULL);
SELECT DISTINCT channel_used FROM marketing_campaigns ORDER BY 1;
SELECT COUNT(*) AS invalid_rows FROM marketing_campaigns
WHERE clicks > impressions OR acquisition_cost <= 0 OR conversion_rate NOT BETWEEN 0 AND 1;

-- 4. BUSINESS QUESTIONS
-- Q1. Spend, CTR, CPC and estimated CPA by channel
SELECT channel_used, SUM(acquisition_cost) AS total_spend,
  ROUND(100.0*SUM(clicks)/SUM(impressions),2) AS ctr_pct,
  ROUND(SUM(acquisition_cost)/SUM(clicks),2) AS cpc,
  ROUND(SUM(acquisition_cost)/SUM(est_conversions),2) AS est_cpa,
  ROUND(AVG(conversion_rate)*100,2) AS avg_conv_pct,
  ROUND(AVG(roi),3) AS avg_roi
FROM v_campaigns GROUP BY channel_used ORDER BY total_spend DESC;

-- Q2. Top 10 campaigns by ROI (ties broken by lower spend)
SELECT campaign_id, company, campaign_type, channel_used, roi, acquisition_cost
FROM marketing_campaigns ORDER BY roi DESC, acquisition_cost LIMIT 10;

-- Q3. High clicks but low conversion rate
SELECT campaign_id, campaign_type, channel_used, clicks, conversion_rate
FROM marketing_campaigns
WHERE clicks >= 900 AND conversion_rate <= 0.02
ORDER BY clicks DESC, conversion_rate LIMIT 20;

-- Q4. Monthly performance with running spend (window function)
WITH m AS (
  SELECT DATE_TRUNC('month', campaign_date)::DATE AS month, SUM(acquisition_cost) AS spend,
    SUM(est_conversions) AS conversions, AVG(roi) AS avg_roi
  FROM v_campaigns GROUP BY 1)
SELECT month, spend, SUM(spend) OVER (ORDER BY month) AS running_spend,
  ROUND(conversions) AS est_conversions, ROUND(avg_roi,3) AS avg_roi
FROM m ORDER BY month;

-- Q5. Best channel for each customer segment (CTE + RANK)
WITH s AS (
  SELECT customer_segment, channel_used, COUNT(*) AS campaigns, AVG(roi) AS avg_roi
  FROM marketing_campaigns GROUP BY 1,2),
r AS (SELECT *, RANK() OVER (PARTITION BY customer_segment ORDER BY avg_roi DESC) AS rnk FROM s)
SELECT customer_segment, channel_used, campaigns, ROUND(avg_roi,3) AS avg_roi
FROM r WHERE rnk = 1 ORDER BY customer_segment;

-- Q6. High ROI with below-average spend (subquery)
SELECT campaign_id, channel_used, roi, acquisition_cost
FROM marketing_campaigns
WHERE roi >= 7.5 AND acquisition_cost < (SELECT AVG(acquisition_cost) FROM marketing_campaigns)
ORDER BY roi DESC, acquisition_cost LIMIT 20;

-- Q7. Channels with above-average ROI (HAVING)
SELECT channel_used, ROUND(AVG(roi),3) AS avg_roi
FROM marketing_campaigns GROUP BY channel_used
HAVING AVG(roi) > (SELECT AVG(roi) FROM marketing_campaigns)
ORDER BY avg_roi DESC;

-- Q8. ROI bands (CASE WHEN)
SELECT CASE WHEN roi >= 6 THEN 'High' WHEN roi >= 4 THEN 'Medium' ELSE 'Low' END AS roi_band,
  COUNT(*) AS campaigns, ROUND(AVG(acquisition_cost),2) AS avg_spend
FROM marketing_campaigns GROUP BY 1 ORDER BY 2 DESC;

-- Q9. Each campaign type compared with its channel average (JOIN)
WITH ch AS (SELECT channel_used, AVG(roi) AS channel_roi FROM marketing_campaigns GROUP BY 1)
SELECT c.channel_used, c.campaign_type, ROUND(AVG(c.roi),3) AS avg_roi,
  ROUND(AVG(c.roi) - ch.channel_roi,3) AS vs_channel_avg
FROM marketing_campaigns c JOIN ch USING (channel_used)
GROUP BY c.channel_used, c.campaign_type, ch.channel_roi
ORDER BY vs_channel_avg DESC;

-- 5. FINDINGS (from a test run on the 200,000-row file)
-- * No duplicate IDs, missing values or invalid values.
-- * Channels are nearly identical: avg ROI 4.99-5.02, CTR 9.9%-10.0%, est. CPA 282-285.
-- * Monthly differences in spend mostly follow month length; avg ROI stays near 5.0.
-- * "Best" channel per segment leads by very little; do not treat it as proof.
-- * Recommendation: do not move budget on these results. Verify the data source and
--   metric definitions, then test channel changes with a controlled experiment.


