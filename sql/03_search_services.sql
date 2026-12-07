-- Documents: two search services, split by audience at the source.
-- A Cortex Search service answers with its owner's rights. Any role with USAGE on the service can
-- retrieve everything it indexed, so the split is in the source query and in the grants.
-- Written against the Snowflake documentation, December 2026.
-- Run it in a development account first.
-- Cortex Search over HR documents ran in production. The split by audience here is the design I recommend.


USE ROLE PLATFORM_ENGINEER;

CREATE TABLE IF NOT EXISTS PROD.PEOPLE.POLICY_CHUNK (
  CHUNK_ID   STRING,
  DOC_ID     STRING,
  TITLE      STRING,
  DOC_TYPE   STRING,     -- policy, agreement, procedure
  AUDIENCE   STRING,     -- 'all' or 'hr'
  CHUNK_TEXT STRING
);

-- For every employee: public policies only.
CREATE OR REPLACE CORTEX SEARCH SERVICE PROD.PEOPLE.POLICY_SEARCH_ALL
  ON CHUNK_TEXT
  ATTRIBUTES DOC_TYPE
  WAREHOUSE = SEARCH_WH
  TARGET_LAG = '1 day'
  AS (
    SELECT CHUNK_ID, DOC_ID, TITLE, DOC_TYPE, CHUNK_TEXT
    FROM PROD.PEOPLE.POLICY_CHUNK
    WHERE AUDIENCE = 'all'
  );

-- For HR: everything.
CREATE OR REPLACE CORTEX SEARCH SERVICE PROD.PEOPLE.POLICY_SEARCH_HR
  ON CHUNK_TEXT
  ATTRIBUTES DOC_TYPE, AUDIENCE
  WAREHOUSE = SEARCH_WH
  TARGET_LAG = '1 day'
  AS (
    SELECT CHUNK_ID, DOC_ID, TITLE, DOC_TYPE, AUDIENCE, CHUNK_TEXT
    FROM PROD.PEOPLE.POLICY_CHUNK
  );

GRANT USAGE ON CORTEX SEARCH SERVICE PROD.PEOPLE.POLICY_SEARCH_ALL TO ROLE ALL_EMPLOYEES;
GRANT USAGE ON CORTEX SEARCH SERVICE PROD.PEOPLE.POLICY_SEARCH_HR  TO ROLE PEOPLE_ANALYST;

-- Check a service before any agent uses it. The filter is a convenience, not access control.
SELECT PARSE_JSON(
  SNOWFLAKE.CORTEX.SEARCH_PREVIEW(
    'PROD.PEOPLE.POLICY_SEARCH_ALL',
    '{"query": "how many vacation days after one year", "columns": ["TITLE", "CHUNK_TEXT"], "filter": {"@eq": {"DOC_TYPE": "policy"}}, "limit": 3}'
  )
)['results'] AS results;
