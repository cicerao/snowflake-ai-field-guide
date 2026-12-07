-- People (HR): the tables, a masking policy, and row access by manager.
-- Written against the Snowflake documentation, December 2026.
-- Run it in a development account first.
-- Masking on personal data and row access by manager ran in production. The script is a rewrite with invented names.


USE ROLE PLATFORM_ENGINEER;

CREATE TABLE IF NOT EXISTS PROD.PEOPLE.EMPLOYEE (
  EMPLOYEE_ID    NUMBER,
  FULL_NAME      STRING,
  TAX_ID         STRING,
  COST_CENTER    STRING,
  SITE           STRING,
  MONTHLY_SALARY NUMBER(12, 2),
  HIRE_DATE      DATE
);

-- One row per employee per day with a clock in. Headcount is counted from this table.
CREATE TABLE IF NOT EXISTS PROD.PEOPLE.TIME_CLOCK_DAY (
  EMPLOYEE_ID  NUMBER,
  WORK_DATE    DATE,
  FIRST_PUNCH  TIMESTAMP_NTZ,
  WORKED_HOURS NUMBER(5, 2)
);

-- Who manages whom, flattened to any depth. Rebuilt daily by the pipeline. Kept small on purpose.
CREATE TABLE IF NOT EXISTS PROD.GOVERNANCE.MANAGER_REPORTS (
  MANAGER_LOGIN STRING,   -- the Snowflake user name of the manager
  EMPLOYEE_ID   NUMBER
);

-- Tax identifier: payroll sees it. Everyone else sees the last three characters.
CREATE OR REPLACE MASKING POLICY PROD.GOVERNANCE.MASK_TAX_ID AS (VAL STRING) RETURNS STRING ->
  CASE WHEN IS_ROLE_IN_SESSION('PEOPLE_PAYROLL') THEN VAL
       ELSE CONCAT('***', RIGHT(VAL, 3)) END;

-- Salary: payroll and HR analysts see it. Everyone else gets no value.
CREATE OR REPLACE MASKING POLICY PROD.GOVERNANCE.MASK_SALARY AS (VAL NUMBER(12, 2)) RETURNS NUMBER(12, 2) ->
  CASE WHEN IS_ROLE_IN_SESSION('PEOPLE_PAYROLL') OR IS_ROLE_IN_SESSION('PEOPLE_ANALYST') THEN VAL
       ELSE NULL END;

-- Rows: payroll and HR analysts see everyone. A manager sees the people below them.
CREATE OR REPLACE ROW ACCESS POLICY PROD.GOVERNANCE.RAP_BY_MANAGER AS (EMP_ID NUMBER) RETURNS BOOLEAN ->
  IS_ROLE_IN_SESSION('PEOPLE_PAYROLL')
  OR IS_ROLE_IN_SESSION('PEOPLE_ANALYST')
  OR EXISTS (SELECT 1 FROM PROD.GOVERNANCE.MANAGER_REPORTS R
             WHERE R.MANAGER_LOGIN = CURRENT_USER() AND R.EMPLOYEE_ID = EMP_ID);

ALTER TABLE PROD.PEOPLE.EMPLOYEE MODIFY COLUMN TAX_ID SET MASKING POLICY PROD.GOVERNANCE.MASK_TAX_ID;
ALTER TABLE PROD.PEOPLE.EMPLOYEE MODIFY COLUMN MONTHLY_SALARY SET MASKING POLICY PROD.GOVERNANCE.MASK_SALARY;
ALTER TABLE PROD.PEOPLE.EMPLOYEE ADD ROW ACCESS POLICY PROD.GOVERNANCE.RAP_BY_MANAGER ON (EMPLOYEE_ID);
ALTER TABLE PROD.PEOPLE.TIME_CLOCK_DAY ADD ROW ACCESS POLICY PROD.GOVERNANCE.RAP_BY_MANAGER ON (EMPLOYEE_ID);

-- The test that matters. Run it as a manager and as a role with no HR access, on the real volume.
-- USE ROLE PEOPLE_MANAGER;
-- SELECT COUNT(*) FROM PROD.PEOPLE.EMPLOYEE;                 -- only this manager's reports
-- SELECT TAX_ID, MONTHLY_SALARY FROM PROD.PEOPLE.EMPLOYEE;   -- masked
