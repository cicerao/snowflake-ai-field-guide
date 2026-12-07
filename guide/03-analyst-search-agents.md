# 3. Analyst, Search, and Agents

Three features, and my first question for each is the same: whose rights does it use?

## The map

| Feature | What it does | Whose rights apply |
|---|---|---|
| Cortex Analyst | Turns a question into SQL over a semantic view | The caller's role runs the SQL, so policies on the tables apply |
| Cortex Search | Finds passages in text, by meaning and by keyword | The service owner's. Any role with `USAGE` on the service can retrieve everything it indexed |
| Cortex Agent | A model that plans and calls tools: Analyst, Search, procedures, MCP servers | The caller needs privileges on the agent and on what its tools use. Each tool then follows its own rule above |
| Snowflake managed MCP server | Exposes tools to an outside client such as Claude | Each user signs in, and queries run under that user's role |

## Cortex Analyst

It generates SQL and runs it in your warehouse under the caller's role. It answers questions that SQL can answer, and nothing else. It keeps no state between requests, so a long conversation gets more expensive with each turn.

The documentation now recommends reaching it through Cortex Agents. I would still test the semantic view through Analyst alone first, because it isolates the question "is the SQL right" from everything an agent adds.

## Cortex Search and the rule that does not carry over

This is the trap. A Cortex Search service runs with owner's rights. The documentation is direct about it: a role that can query the service can query any of the data it indexed, whatever that role's privileges on the source tables. A row access policy on the source table does not filter search results.

There is an option, `INHERIT_DATA_GOVERNANCE_POLICIES`, that makes a service honor the policies on its base table. It needs a primary key, and it is enforced only for queries through two SQL functions. An agent's search tool is not one of them, so I do not design around it.

What I do:

1. Split by audience at the source. One service for all employees, one for HR, each built from a query that selects only its audience's documents.
2. Grant `USAGE` on each service to the matching role and to nobody else.
3. Use attribute filters for convenience, such as document type or site. A filter the client sends is not access control.
4. Keep documents with personal data out of any general index.

The HR assistant I ran searched more than 2,000 documents, so the audience question was the first one I had to answer.

## Agents

An agent is a schema level object: a model, instructions, a list of tools, and a budget. A tool is a semantic view through Analyst, a search service, a stored procedure or function, or an MCP server.

### Do

- Give each tool a description written for the model: what it answers and what it does not.
- Set the orchestration budget in seconds and tokens. An agent without one can loop on a hard question.
- Put arithmetic in SQL. A comparison between two periods is a procedure or a metric. The model reports it.
- Make every action a request. A procedure that changes data inserts a pending row, and a person approves it.
- One agent per audience. The agent for supervisors and the agent for HR are different objects with different grants.

### Avoid

- An agent that owns broad access through a service user, with the real user's identity passed as text in the prompt.
- Ten tools on one agent. The planning gets worse and the review gets impossible.
- Treating the model's text as trusted. Names are checked against lists and values go into SQL as parameters.

## Claude in front of Snowflake

My production assistant today is Claude with a Model Context Protocol server I wrote in Python: data queries, document search, and business actions as tools, authenticated and scoped per user and role. Snowflake now offers a managed MCP server that does the identity part for you: each user signs in, and row access and masking policies keyed on the current user or role keep working. Starting today, I would evaluate that before writing my own.

## Sources

- [Cortex Analyst](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-analyst)
- [Query a Cortex Search Service, querying with owner's rights](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-search/query-cortex-search-service)
- [CREATE CORTEX SEARCH SERVICE](https://docs.snowflake.com/en/sql-reference/sql/create-cortex-search)
- [Cortex Agents](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-agents)
- [CREATE AGENT](https://docs.snowflake.com/en/sql-reference/sql/create-agent)
- [Snowflake managed MCP or the Cortex Agents REST API](https://docs.snowflake.com/en/developer-guide/cortex-ai-cookbook/mcp-or-agent-rest-api)
