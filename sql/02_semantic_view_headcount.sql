-- The definition of headcount, as a semantic view.
-- My production model was a YAML semantic model. This is the same definition in the current form.
-- Written against the Snowflake documentation, December 2026.
-- Run it in a development account first.
-- The definition ran in production. Its semantic view form is written from the documentation.


USE ROLE PLATFORM_ENGINEER;

CREATE OR REPLACE SEMANTIC VIEW PROD.PEOPLE.HR_HEADCOUNT
  TABLES (
    employees AS PROD.PEOPLE.EMPLOYEE
      PRIMARY KEY (EMPLOYEE_ID)
      WITH SYNONYMS ('staff', 'people')
      COMMENT = 'One row per employee.',
    attendance AS PROD.PEOPLE.TIME_CLOCK_DAY
      PRIMARY KEY (EMPLOYEE_ID, WORK_DATE)
      COMMENT = 'One row per employee per day with a clock in.'
  )
  RELATIONSHIPS (
    attendance_to_employee AS attendance (EMPLOYEE_ID) REFERENCES employees
  )
  FACTS (
    attendance.worked_hours AS WORKED_HOURS
      COMMENT = 'Hours between the first and the last punch of the day.'
  )
  DIMENSIONS (
    employees.cost_center AS COST_CENTER
      WITH SYNONYMS ('department', 'area')
      COMMENT = 'Cost center the employee belongs to.',
    employees.site AS SITE
      WITH SYNONYMS ('plant', 'unit')
      COMMENT = 'Site where the employee works.',
    attendance.work_date AS WORK_DATE
      WITH SYNONYMS ('day', 'date')
      COMMENT = 'Calendar day of the clock in.'
  )
  METRICS (
    attendance.headcount AS COUNT(DISTINCT attendance.EMPLOYEE_ID)
      WITH SYNONYMS ('staff on site', 'people present', 'head count')
      COMMENT = 'Distinct employees with a clock in on the day. People on the shift schedule who did not clock in are not counted, because payroll pays against the time clock. Owner: head of HR.',
    attendance.total_hours AS SUM(attendance.worked_hours)
      COMMENT = 'Hours worked, from the time clock.'
  )
  COMMENT = 'Headcount and hours from the time clock. One subject, two tables.'
  AI_SQL_GENERATION 'Headcount always comes from the headcount metric. Never count rows of the employee table to answer a headcount question. When no date is given, use yesterday.'
  AI_VERIFIED_QUERIES (
    headcount_by_cost_center_yesterday AS (
      QUESTION 'What was the headcount by cost center yesterday?'
      SQL 'SELECT * FROM SEMANTIC_VIEW(PROD.PEOPLE.HR_HEADCOUNT DIMENSIONS employees.cost_center METRICS attendance.headcount WHERE attendance.work_date = CURRENT_DATE - 1)'
    )
  );

-- To query a semantic view a role needs SELECT on the semantic view, not on the tables under it.
GRANT SELECT ON SEMANTIC VIEW PROD.PEOPLE.HR_HEADCOUNT TO ROLE PEOPLE_READ;

-- Check the metric with plain SQL before any model reads it.
SELECT * FROM SEMANTIC_VIEW(
    PROD.PEOPLE.HR_HEADCOUNT
    DIMENSIONS employees.cost_center
    METRICS attendance.headcount
    WHERE attendance.work_date = CURRENT_DATE - 1
  );

-- And check it as the most restricted role that can reach it. A manager should get their own team's count.
-- USE ROLE PEOPLE_MANAGER;
