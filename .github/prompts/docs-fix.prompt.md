---
description: Reproduce workflow errors, correct the documentation and retest
agent: agent
argument-hint: "chapter or page relative to docs/"
---
For `/docs-fix`, use [irislab-validator](../../.agents/skills/irislab-validator/SKILL.md) in fix mode and [irislab-writer](../../.agents/skills/irislab-writer/SKILL.md). Ask for the scope if missing. Reproduce failures in a fresh IrisLab Dev Container, correct only verified documentation errors and retest in a fresh container.