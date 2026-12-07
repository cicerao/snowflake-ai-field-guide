-- The monthly review, as queries over ACCOUNT_USAGE.
-- Column names follow the documented views. Check the AI usage views in your account before scheduling:
-- they are recent and their columns have changed between releases.
-- Written against the Snowflake documentation, December 2026.
-- Run it in a development account first.
-- The warehouse review and resource monitors ran in production. The AI usage queries are written from the documentation.


-- 1. Credits by warehouse in the last 30 days, with the share used outside working hours.
SELECT WAREHOUSE_NAME,
       ROUND(SUM(CREDITS_USED), 1) AS credits,
       ROUND(SUM(IFF(HOUR(START_TIME) < 6 OR HOUR(START_TIME) >= 20, CREDITS_USED, 0)), 1) AS credits_outside_hours,
       ROUND(100 * credits_outside_hours / NULLIF(credits, 0), 0) AS pct_outside_hours
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE START_TIME >= DATEADD(day, -30, CURRENT_TIMESTAMP())
GROUP BY WAREHOUSE_NAME
ORDER BY credits DESC;

-- 2. Warehouses that used credits and ran no query in 30 days.
WITH used AS (
  SELECT WAREHOUSE_NAME, SUM(CREDITS_USED) AS credits
  FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
  WHERE START_TIME >= DATEADD(day, -30, CURRENT_TIMESTAMP())
  GROUP BY WAREHOUSE_NAME
), queried AS (
  SELECT DISTINCT WAREHOUSE_NAME
  FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
  WHERE START_TIME >= DATEADD(day, -30, CURRENT_TIMESTAMP())
)
SELECT u.WAREHOUSE_NAME, u.credits
FROM used u LEFT JOIN queried q ON q.WAREHOUSE_NAME = u.WAREHOUSE_NAME
WHERE q.WAREHOUSE_NAME IS NULL;

-- 3. A resource monitor on the warehouse people ask questions from.
USE ROLE ACCOUNTADMIN;
CREATE OR REPLACE RESOURCE MONITOR ASK_WH_MONTHLY
  WITH CREDIT_QUOTA = 100 FREQUENCY = MONTHLY START_TIMESTAMP = IMMEDIATELY
  TRIGGERS ON 80 PERCENT DO NOTIFY
           ON 100 PERCENT DO SUSPEND;
ALTER WAREHOUSE ASK_WH SET RESOURCE_MONITOR = ASK_WH_MONTHLY;

-- 4. AI credits. Start by looking at what each view holds in your account.
SELECT * FROM SNOWFLAKE.ACCOUNT_USAGE.CORTEX_AGENT_USAGE_HISTORY   LIMIT 10;
SELECT * FROM SNOWFLAKE.ACCOUNT_USAGE.CORTEX_ANALYST_USAGE_HISTORY LIMIT 10;

-- 5. The same spend on the invoice side, by service type and day.
SELECT SERVICE_TYPE, DATE_TRUNC('day', START_TIME) AS day, ROUND(SUM(CREDITS_USED), 2) AS credits
FROM SNOWFLAKE.ACCOUNT_USAGE.METERING_HISTORY
WHERE START_TIME >= DATEADD(day, -30, CURRENT_TIMESTAMP())
  AND SERVICE_TYPE NOT IN ('WAREHOUSE_METERING')
GROUP BY SERVICE_TYPE, day
ORDER BY day, credits DESC;
