---
description: Plan a whole-chapter refactor or apply its approved plan with --apply
agent: agent
argument-hint: "chapter-NN [changes, explicit approval or --apply]"
---
Use [irislab-planner](../../.agents/skills/irislab-planner/SKILL.md) for `/docs-refactor`. Require an existing chapter. By default, create, revise or approve its refactor plan only. Stop before editing course pages.

Only if the user supplies `--apply`, check for explicit approval of the current saved plan. Accept approval in this request, but never combine revisions with approval or treat the flag itself as approval. If approved, use [irislab-writer](../../.agents/skills/irislab-writer/SKILL.md) to apply the plan. Otherwise ask for the missing plan or approval and stop.