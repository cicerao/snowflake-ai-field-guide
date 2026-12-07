# 2. The definition

The first wrong answer from an assistant is rarely about permissions. It is about meaning.

On the HR assistant I built, operations counted everyone on the shift schedule, including people who never clocked in. HR counted from the time clock. Both numbers were called headcount. The time clock won, because payroll pays against it. I wrote that rule into the semantic model, with the synonyms people used and a verified query, and the argument ended. The agent was the easy part.

## Where the definition lives

In a semantic view. It is a schema level object that describes logical tables, the relationships between them, facts, dimensions, and metrics. Each of those can carry synonyms and a comment. It can also hold instructions for SQL generation and a list of verified queries: a question and the SQL that answers it.

Snowflake recommends semantic views for new work. The YAML semantic model file on a stage is still supported, and the documentation calls it legacy. My production model was YAML, so the version in [`sql/02_semantic_view_headcount.sql`](../sql/02_semantic_view_headcount.sql) is the same model written in the current form.

A semantic view can be queried directly, without a model in the loop:

```sql
SELECT * FROM SEMANTIC_VIEW(
    prod.people.hr_headcount
    DIMENSIONS employees.cost_center
    METRICS attendance.headcount
  );
```

That matters for testing. The metric can be checked with plain SQL before any model reads it.

## Access on a semantic view

To query a semantic view a role needs `SELECT` on the semantic view. It does not need `SELECT` on the tables underneath. So the grant on the semantic view is the gate, and the policies on the base tables are the row and column control. Snowflake's own guidance is to use masking and row access policies on the underlying data for that.

I would not take that on trust. The first test of any semantic view is a query as the most restricted role that can reach it.

## Do

- One metric, one definition, one owner. The owner is a person in the business, named in the comment.
- Put the rule in the metric expression, and the reason in the comment.
- Add the synonyms people really say. The questions users ask are the best source.
- Add a verified query for each question that matters. It is the cheapest way to make the common question answer the same way every time.
- Feed the dashboard and the assistant from the same definition. When they disagree, people stop using both.
- Keep each semantic view small. One subject, a handful of tables.

## Avoid

- Letting the model infer a business rule from column names.
- A semantic view that covers the whole warehouse. The model has more ways to be wrong, and nobody can review it.
- Synonyms that collide across metrics. If "volume" means tons in one place and orders in another, pick, and write it down.
- Sensitive values in comments and synonyms. Metadata is readable by anyone who can see the object.

## Sources

- [Overview of semantic views](https://docs.snowflake.com/en/user-guide/views-semantic/overview)
- [CREATE SEMANTIC VIEW](https://docs.snowflake.com/en/sql-reference/sql/create-semantic-view)
- [Querying semantic views](https://docs.snowflake.com/en/user-guide/views-semantic/querying)
- [Best practices for developing and deploying semantic views](https://docs.snowflake.com/en/user-guide/views-semantic/best-practices-dev)
