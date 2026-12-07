-- One agent for HR analysts: the headcount definition and the HR documents.
-- The specification keys follow the CREATE AGENT reference as of December 2026. Check the reference for
-- how to name the warehouse that runs the Analyst tool's SQL before you run this.
-- Written against the Snowflake documentation, December 2026.
-- Run it in a development account first.
-- Cortex Agents on top of Analyst and Search ran in production. This specification is written from the documentation.


USE ROLE PLATFORM_ENGINEER;

CREATE OR REPLACE AGENT PROD.AI.HR_ANALYST_ASSISTANT
  COMMENT = 'Headcount and HR policy questions for HR analysts. Owner: head of HR.'
  FROM SPECIFICATION
  $$
  models:
    orchestration: auto
  orchestration:
    budget:
      seconds: 60
      tokens: 16000
  instructions:
    response: "Answer with the number and the rule behind it. If a question cannot be answered from the tools, say so. Never estimate a number."
    orchestration: "Use headcount for any question about how many people worked. Use hr_documents for questions about policies and agreements."
    sample_questions:
      - question: "What was the headcount by cost center yesterday?"
      - question: "What does the policy say about overtime on Sundays?"
  tools:
    - tool_spec:
        type: cortex_analyst_text_to_sql
        name: headcount
        description: "Headcount and hours worked from the time clock, by cost center, site, and day. Does not contain salaries."
    - tool_spec:
        type: cortex_search
        name: hr_documents
        description: "HR policies, agreements, and procedures. Returns passages with the document title."
  tool_resources:
    headcount:
      semantic_view: PROD.PEOPLE.HR_HEADCOUNT
    hr_documents:
      search_service: PROD.PEOPLE.POLICY_SEARCH_HR
      max_results: 5
      id_column: CHUNK_ID
      title_column: TITLE
  $$;

GRANT USAGE ON AGENT PROD.AI.HR_ANALYST_ASSISTANT TO ROLE PEOPLE_ANALYST;

-- The agent for all employees is a second object with one tool, POLICY_SEARCH_ALL, and its own grant.
-- Two audiences, two agents.
