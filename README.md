# Snowflake AI field guide

How I put AI in front of governed data on Snowflake: access first, then the definition, then the assistant, then the evaluation and the bill. What to do, what to avoid, and why, with examples from three business domains: people (HR), supply chain, and field operations.

This is a guide and a set of SQL scripts. It was written in December 2026, and every product claim was checked against the Snowflake documentation on that date. The designs ran in production on platforms I built. The scripts are a rewrite with invented names, and the section "What ran in production" says which parts come from the documentation.

## Who this is for

An architect or lead engineer who has been asked for "an assistant on top of our data" and has to answer three questions before building it:

1. Which role does the answer run as, and does every tool agree?
2. Who owns the meaning of the number the assistant is about to say out loud?
3. What will it cost, and who notices when it starts answering wrong?

## The short version

Seven positions I hold. Each one has a chapter behind it.

1. **Access is settled before any AI object exists.** Roles by domain, row access policies and masking policies on the base tables. The assistant inherits them or it does not ship.
2. **The definition is a database object with an owner.** A semantic view holds the metric, its synonyms, and the verified question. The department head signs the definition, and the platform team writes the SQL.
3. **Structured answers and document answers follow different access rules.** A semantic view query respects the policies on the tables under it. A Cortex Search service answers with its owner's rights, so every role that can query it sees everything it indexed.
4. **An agent is a list of tools with a budget.** The model plans and narrates. The number comes from SQL, the passage comes from the index, and any action goes through a person.
5. **No change ships without the evaluation set.** Questions with expected values computed from the source, including questions where the right answer is a refusal.
6. **AI spend is reviewed like warehouse spend.** By query, on a schedule, with a named owner per agent.
7. **It is delivered when people use it without me.** The first use case is chosen by the decision it serves, and the result is measured in the business.

## Where these positions come from

I have run Snowflake in production since 2021, on two platforms.

On the first, an industrial group's data platform that I built and ran for six years, I designed the access model: roles by cost center and domain, masking on personal data, and row access by manager, so that one pipeline served each manager at their own scope. On top of it I built an HR assistant with Cortex Analyst over a semantic model I wrote and Cortex Search over more than 2,000 HR documents. It answered more than 200 questions a week in under a minute. The same questions used to take three to four days. The hard part was getting HR and operations to agree on what headcount means.

On the second, a forestry and manufacturing group, I built the platform on Snowflake as its one engineer, and I put Claude in front of it through a Model Context Protocol server I wrote in Python. It launched with more than 40 users, and more than 50 people use it every week now. An evaluation set reruns before any prompt, skill, or model change ships.

The cost chapter comes from one review on the first platform: warehouses created by other teams were running around the clock with no business reason. I went through them one by one, and their cost fell 70 percent.

## Chapters

| | Chapter | The question it answers |
|---|---|---|
| 1 | [Access before AI](guide/01-access.md) | Roles, row access policies, masking, and who may call the AI features at all |
| 2 | [The definition](guide/02-definitions.md) | Semantic views, synonyms, verified queries, and who owns a metric |
| 3 | [Analyst, Search, and Agents](guide/03-analyst-search-agents.md) | Whose rights each tool uses, and how to design around the difference |
| 4 | [Evaluation](guide/04-evaluation.md) | What a golden set contains and when it runs |
| 5 | [Cost](guide/05-cost.md) | Warehouses, AI credits, budgets, and the monthly review |
| 6 | [Three domains](guide/06-three-domains.md) | The same rules applied to people, supply chain, and field operations |
| 7 | [Adoption and impact](guide/07-adoption.md) | How an assistant gets used, and how to show what it changed |

The scripts in [`sql/`](sql/) implement what the chapters describe. [`eval/golden.yaml`](eval/golden.yaml) is the evaluation set for the HR example.

## What I have run and what I have studied

| Topic | Where it comes from |
|---|---|
| Roles by cost center and domain, grants as code with Terraform | Production |
| Masking policies on personal data, row access policies by manager | Production |
| Cortex Analyst over a semantic model, Cortex Search over documents, Cortex Agents on top of both | Production, on the HR assistant |
| Semantic views in SQL | Written from the documentation. My production model used the YAML format, which Snowflake now treats as legacy |
| An MCP server in front of Snowflake, with tools scoped by user and role | Production, written by me in Python |
| The Snowflake managed MCP server | Studied |
| Evaluation sets with expected values from the source | Production, run in Python. The agent evaluations in Snowsight I have studied |
| Resource monitors, account usage review of warehouses | Production |
| Budgets and per user quotas for AI credits | Studied |
| Policy inheritance in Cortex Search, tag based masking | Studied |

## What ran in production

None of the scripts is a copy of company code. Each is a rewrite with invented names, so adapt it to your account and run it in a development account first.

| Script | What ran in production | What is written from the documentation |
|---|---|---|
| `00_roles_and_grants.sql` | Roles by cost center and domain, grants as code | Taking the Cortex role back from `PUBLIC` |
| `01_people_policies.sql` | Masking on personal data and row access by manager | |
| `02_semantic_view_headcount.sql` | The headcount definition, with its synonyms and verified query, as a YAML semantic model | The semantic view form of it |
| `03_search_services.sql` | Cortex Search over more than 2,000 HR documents | The split into two services by audience |
| `04_agent.sql` | Cortex Agents on top of Analyst and Search, on the HR assistant | The `CREATE AGENT` specification |
| `05_cost_queries.sql` | The warehouse review and resource monitors | The AI usage views |

## Names that changed

| Name today | Name you may know |
|---|---|
| Semantic view | Semantic model YAML file on a stage |
| Snowflake CoWork | Snowflake Intelligence |
| Snowflake CoCo | Cortex Code |
| Cortex Agents as the entry point | Calling the Cortex Analyst API directly. The documentation now recommends agents |

Some object and view names still carry the old name, for example `SNOWFLAKE_INTELLIGENCE_USAGE_HISTORY`.

## About me

Cicero Meschke, Orlando, FL. [linkedin.com/in/cicerovm](https://www.linkedin.com/in/cicerovm). The platform behind these opinions is described in [platform-case-study](https://github.com/cicerao/platform-case-study). The Databricks counterpart of this guide is [unity-catalog-field-guide](https://github.com/cicerao/unity-catalog-field-guide).

## License

MIT
