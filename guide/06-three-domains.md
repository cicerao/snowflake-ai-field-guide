# 6. Three domains

The same five steps, applied to three parts of a company. The scripts are in [`sql/`](../sql/).

## People (HR)

**What is at stake.** Salaries, tax identifiers, absence records.

**Access.** Payroll sees everything. HR analysts see everything except tax identifiers. A manager sees their reports, through a row access policy that reads a manager to employee mapping.

**The definition.** Headcount is the number of distinct employees with a clock in on the day. The rule is in the semantic view, with "staff on site" and "people present" as synonyms and a verified query for "headcount by cost center yesterday".

**The assistant.** One agent for HR analysts with two tools: the headcount semantic view, and a search service over HR policies. A second search service, for all employees, indexes only the public policies. No general index contains a document with personal data.

**What to avoid.** One search service over every HR document with a filter the client is trusted to send.

## Supply chain

**What is at stake.** A number that sales, logistics, and the customer all quote: on time in full.

**Access.** By region and customer group, through roles. Less sensitive than HR, and the more common failure here is two definitions.

**The definition.** OTIF at invoice grain: a line counts when it shipped complete and arrived by the promised date. I ran this definition in production in a semantic layer over more than 3,000 orders a day, and the dashboards and the assistant read the same measure. The [dbt-otif](https://github.com/cicerao/dbt-otif) repository has a runnable version of the model.

**The assistant.** A tool that returns OTIF by any dimension, and a procedure that explains a change between two weeks by listing the late lines. The model narrates the list. It does not compute the rate.

**What to avoid.** Letting the assistant answer from order lines directly. It will produce a third definition.

## Field operations

**What is at stake.** A wrong number sends a crew to the wrong place.

**Access.** By site, through roles. Contractors see their own machines.

**The definition.** The production day runs from 06:00 to 06:00, and a night shift belongs to the day it started. Field data from offline tablets arrives late, and each record lands in the production day it belongs to. On the platform I run today, production and operations reported two numbers for the same day until we reconciled a week against the scale tickets and wrote one rule.

**The assistant.** Supervisors ask in plain language and get the same number as the dashboard. Projections cross the history with the weather forecast for the site. Any action, such as a request for a maintenance window, creates a pending request.

**What to avoid.** A separate calendar in the assistant. If the dashboard and the assistant disagree on what "yesterday" means, both lose.

## What the three have in common

- Policies on the base tables, written before the first AI object.
- One definition per metric, with a named owner, read by the dashboard and by the assistant.
- Documents split by audience at the source.
- An evaluation set with numbers, definitions, refusals, and out of scope questions.
- A cost line with an owner.
