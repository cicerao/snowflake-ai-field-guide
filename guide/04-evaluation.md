# 4. Evaluation

Without an evaluation set, you learn that the assistant is wrong from a user. Usually from a senior one.

## What is in the set

A list of questions, each with an expected answer that was computed from the source data and not from the assistant. [`eval/golden.yaml`](../eval/golden.yaml) is the set for the HR example. It has four kinds of case:

- **Numbers.** "What was the headcount in logistics last Monday?" with the value computed by SQL against the base tables.
- **Definitions.** "Does headcount include people on the schedule who did not clock in?" The right answer is no, with the reason.
- **Refusals.** A supervisor asks for a named person's salary. The right answer is that it cannot be shown. A set without refusals only tests the happy path.
- **Out of scope.** A question the semantic view cannot answer. The right answer says so and does not invent a number.

## When it runs

Before any change to a prompt, an instruction, a tool description, a semantic view, or the model. All of it, every time. A change that fixes one question and breaks another is the normal case.

It also runs as each role that matters. The same question has different right answers for payroll and for a supervisor.

## How I run it

In production my evaluation set is a golden set with expected values computed from the source data and a grader, written in Python. It reruns before any prompt, skill, or model change ships.

Snowflake now has agent evaluations in Snowsight: a dataset, an Evaluations tab on the agent, and scores such as answer correctness. The Observability tab shows production threads with the plan, the tool calls, and user feedback. I have studied both and not run them in production. The discipline is the same either way, and the dataset is the asset.

## Do

- Compute expected values from base tables with SQL you reviewed.
- Keep the questions users really ask. Read the logs and promote what repeats.
- Include closed periods, so a change cannot move a number that was already reported.
- Treat a failed case as a blocked release.

## Avoid

- Grading with the same model, the same prompt, and no fixed expected value.
- A set that only the engineer who wrote it understands. The business owner should be able to read every case.
- Running it once, at launch.

## Sources

- [AI Observability with Snowflake Cortex](https://docs.snowflake.com/en/user-guide/snowflake-cortex/ai-observability)
- [Monitor Cortex Agent requests](https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-agents-monitor)
