---
name: irislab-planner
description: Use for /docs-outline and /docs-refactor to plan, evaluate, revise or approve new chapters and whole-chapter refactors.
---

# Plan an IrisLab chapter

For `/docs-outline`, accept a topic, pasted draft, file or changes to an existing plan. Ask for a
missing topic or ambiguous target. Use the requested two-digit chapter number
or the next unused number across `docs/chapter-NN/` and `plans/plan-chapter-NN.md`.
Use `plans/plan-chapter-NN.md`. Read any existing plan first. Resolve numbering conflicts with the user.

## Refactor an existing chapter

For `/docs-refactor`, require an existing `docs/chapter-NN/`. Read the entire
chapter in navigation order, its creation plan if present and any existing
`plans/refactor-chapter-NN.md`. Use the latter as the sole refactor plan.
With `--apply`, require `Approved` or record explicit approval of the current
draft from this request. If the plan is missing, unapproved, already implemented
or needs revision, stop. Otherwise hand off to the writer without redrafting.

When planning, identify the reader problem behind each change. Trace prerequisites,
repeated explanations, missing transitions and workflow dependencies across pages.
Map every existing section to its proposed destination, including unchanged pages.
Justify moves, merges, splits, additions and removals. Identify affected incoming
links, anchors, overview and navigation entries. Prefer stable paths and preserve
learning outcomes unless a change is explicitly proposed. Start a fresh draft
for a new refactor after implementation.

## Choose the section structure

For both new and refactored sections, prefer a short explanation followed by
guided practice. After the goal and prerequisites, introduce the problem, the
essential building blocks and how they interact. Then plan how readers will
apply them in IrisLab and verify the result. Use descriptive topic headings.

Choose another sequence when it makes the topic easier to follow. For example,
a CI/CD walkthrough can explain each stage just before readers inspect its
configuration and check its output. Record the reason in the plan. Avoid
inventing an exercise for a purely conceptual section.

## Plan either kind of chapter change

1. Follow `../../references/irislab-source.md` beside this skill. Inspect course
   navigation, related chapter indexes, sibling headings, affected pages and
   linked prerequisites. Compare the proposal with the pinned implementation.
2. Identify the audience, prerequisites and observable final result. Check
   ordering, duplication, missing concepts, workload and scope boundaries.
   Assess Dev Container feasibility from source only. Mark assumptions and
   open questions. Never run reader steps.
3. Create `plans/` at the repository root if needed. Use `templates/plan-chapter.md`
   to create or revise only the selected plan. Preserve accepted decisions and user edits.
   Give each section an outcome, source evidence, headings and a way to check
   understanding or results. Describe what to teach without drafting the prose
   or duplicating source files. Keep plans outside MkDocs navigation.
4. Start new or substantively revised plans as `Draft`. Set `Approved` only
   when the user explicitly approves the current version. Never infer consent
   from a request to revise. For approval alone, change only the status, keeping
   the reviewed source revision. Reserve `Implemented` for the writer.
5. Report the plan path and status, summarize proposed changes and explain the
   main tradeoff. For a draft, ask which changes to adopt or whether to approve.
