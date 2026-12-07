# 1. Access before AI

An assistant is a new reader of your data. If the access model is unclear before it arrives, the assistant makes the problem visible on its first day.

## Who a person is

Roles, in two layers. Access roles hold the grants on objects: `PEOPLE_READ`, `FINANCE_READ`. Functional roles describe a job and inherit access roles: `PEOPLE_ANALYST`, `SITE_SUPERVISOR_NORTH`. Users get functional roles from the identity provider, never a grant of their own.

I organized roles by cost center and domain, because that is how the company already decided who sees what. The org chart had done the design work.

## Which rows and columns

Two policies, attached to the base table, once.

A masking policy decides what a column shows:

```sql
CREATE MASKING POLICY governance.mask_tax_id AS (val STRING) RETURNS STRING ->
  CASE WHEN IS_ROLE_IN_SESSION('PEOPLE_PAYROLL') THEN val
       ELSE CONCAT('***', RIGHT(val, 3)) END;
```

A row access policy decides which rows come back. The rule I ran in production was "a manager sees their reports", with a small mapping table of manager to employee rebuilt by the pipeline. One pipeline, one table, and each manager at their own scope.

Use `IS_ROLE_IN_SESSION`, which follows role inheritance, and keep the policy body short. The policy runs on every query that touches the table.

## Who may call the AI features

This is the part people skip. The database role `SNOWFLAKE.CORTEX_USER` allows calling the Cortex features, and it is granted to `PUBLIC` by default. Every user in the account can spend AI credits until you change that.

Snowflake also has narrower roles: `SNOWFLAKE.CORTEX_ANALYST_USER` for Cortex Analyst only and `SNOWFLAKE.CORTEX_AGENT_USER` for agents.

## Do

- Attach row access and masking policies to base tables before the first semantic view is created.
- Revoke `CORTEX_USER` from `PUBLIC` and grant the narrow role to the functional roles that have a use for it.
- Keep policies and their mapping tables in one governance schema, owned by the platform team.
- Write roles, grants, and warehouses as code. I used the Terraform provider with modules reused across three environments.
- Test every policy as a restricted role, on the largest table, before anything is built on top.

## Avoid

- A service user with broad access that answers for everyone. The policies keyed on the current user stop meaning anything.
- A security rule inside the assistant's instructions. "Do not show salaries" is a request to a model. A masking policy is a guarantee.
- One role per person. In a year nobody remembers why it exists.
- Secondary copies of sensitive tables "for the AI project". The copy has no policies.

## Sources

- [Understanding row access policies](https://docs.snowflake.com/en/user-guide/security-row-intro)
- [Understanding Dynamic Data Masking](https://docs.snowflake.com/en/user-guide/security-column-ddm-intro)
- [Cortex Analyst, access control](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-analyst)
- [Cortex Agents](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-agents)
