# 5. Cost

On the platform I ran for six years, I found warehouses created by other teams running around the clock with no business reason. The signs were in account usage, in the invoice, and in resource monitor alerts. I went through every warehouse, and the cost of those fell 70 percent. Nothing clever was involved. Somebody looked.

AI features add new lines to the same bill, and the same habit applies.

## What costs what

| Feature | How it is charged | Where to see it |
|---|---|---|
| Warehouses | Credits per second while running | `ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY` |
| Cortex Analyst, called directly | Per message. The generated SQL adds warehouse cost | `ACCOUNT_USAGE.CORTEX_ANALYST_USAGE_HISTORY` |
| Cortex Agents | Tokens for orchestration, plus each tool | `ACCOUNT_USAGE.CORTEX_AGENT_USAGE_HISTORY` |
| Cortex Search | Warehouse for refresh, embedding of new or changed text, and serving per GB of indexed data per month, even with no queries | Service usage views and metering history |

Two of those surprise people. A search service costs money while idle, because serving is charged on index size. And an agent conversation costs more with every turn, because the history is processed again.

## The controls

- **Resource monitors** on warehouses: notify at 80 percent of the quota, suspend at 100.
- **Orchestration budget** on each agent: a cap in seconds and tokens for a single run.
- **Budgets** per agent, to track spend and act on a threshold.
- **Per user quotas**, to cap credits by person.
- **A dedicated small warehouse** for search refresh. Snowflake recommends no larger than MEDIUM.

I have run resource monitors in production. Budgets and per user quotas I have studied.

## The monthly review

Four queries, in [`sql/05_cost_queries.sql`](../sql/05_cost_queries.sql):

1. Credits by warehouse, with the share used outside working hours.
2. Warehouses with no query in thirty days.
3. AI credits by agent and by user.
4. Search services by index size and by number of queries served.

Each line has an owner. A line without an owner is the first thing to cut.

## Do

- Tag warehouses and agents with a cost center on creation.
- Choose the model per task. The expensive model gets the questions that need it.
- Set `AUTO_SUSPEND` on every warehouse, and question any exception.
- Send the review to the business owners, with their own line highlighted.

## Avoid

- One large warehouse shared by loading, dashboards, and AI. Nobody can tell what drove the bill.
- A search service over text that nobody queries.
- Leaving `CORTEX_USER` on `PUBLIC`, which lets the whole account spend.

## Sources

- [Cortex Analyst, cost considerations](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-analyst)
- [Cortex Search overview, cost considerations](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-search/cortex-search-overview)
- [CORTEX_AGENT_USAGE_HISTORY view](https://docs.snowflake.com/en/sql-reference/account-usage/cortex_agent_usage_history)
- [Working with resource monitors](https://docs.snowflake.com/en/user-guide/resource-monitors)
