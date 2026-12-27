---
description: Plan a whole-chapter refactor or apply its approved plan with --apply
---
Load irislab-planner. Require an existing chapter. By default, create, revise
or approve its refactor plan only. Stop before editing course pages.

Only with `--apply`, check for explicit approval of the current saved refactor
plan. Accept approval in this request, but never combine revisions with approval
or treat the flag itself as approval. If approved, load irislab-writer to apply
the plan. Otherwise ask for the missing plan or approval and stop.

Request: $ARGUMENTS
