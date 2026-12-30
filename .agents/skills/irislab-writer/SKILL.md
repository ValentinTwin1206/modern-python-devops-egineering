---
name: irislab-writer
description: Use to create or refactor IrisLab chapters from approved plans, add sections, synchronize or review pages, verify MkDocs navigation and builds, or correct verified documentation errors.
---

# Maintain IrisLab documentation

Read `references/style.md` beside this file. Resolve page paths relative to `docs/`.

Read the chapter index, sibling headings and the complete affected pages. Check linked prerequisites and the navigation in `mkdocs.yml` before editing.

## Compare with IrisLab

Follow `../../references/irislab-source.md` beside this skill. During `/docs-fix`, reuse the validator's snapshot and correct only verified documentation errors.

Map full files by their links, titles and surrounding prose. Compare each block to the original after removing only Markdown nesting indentation. Copy complete files verbatim, including comments, then check the resulting block against the source. Preserve intentional excerpts and teaching examples as such. Flag ambiguous mappings. Check paths, flags, dependencies, outputs, links and related explanations across the requested scope. Never edit the upstream repository.

## Apply a chapter plan

For creation, read `plans/plan-chapter-NN.md` from the repository root. If missing, direct the user to `/docs-outline`. Ask before proceeding if the target is ambiguous or already exists. Require `Approved` or explicit approval of the current draft in the request. Record that approval before writing. Never infer approval from the command alone.

For `/docs-refactor --apply`, require an existing chapter and its `Approved` `plans/refactor-chapter-NN.md`. Compare the full chapter against the refactor map before editing. If content or dependencies have changed materially, stop for replanning and renewed approval. Apply only the mapped changes, preserving unrelated edits. Update the overview, navigation, inbound links and anchors together. Check each original topic against its destination and verify that prerequisites still precede use. Never remove content without explicit coverage in the approved map.

For both operations, compare the plan's branch and SHA with the current snapshot. If they differ, recheck the planned evidence and exercises. Flag material discrepancies and request a revised, approved plan before editing pages. Otherwise report any revision change. Follow the approved outcomes, scope and sequence.

For new chapters, use `templates/chapter.md` as the blueprint for the chapter's `index.md`. Adapt its introduction, overview table, column headings and optional admonitions to the chapter's actual content. Keep section links consistent with the planned pages and their order.

Use `templates/section.md` as the starting point for new section pages. Adapt its headings to the subject while maintaining a consistent conceptual-to-practical progression across the chapter. Choose meaningful headings that reflect the actual content rather than enforcing fixed titles.

Reuse the adapted section structure throughout the chapter. Mark the plan `Implemented` only after all planned pages, navigation and checks succeed.

## Edit or review

- For routine edits without a plan, infer established headings and topic-specific slots from siblings. Match heading levels, order and terminology. Report conflicting patterns rather than silently restructuring unrelated pages.
- Use the planned `chapter-NN/index.md` and the next unused `section-NN.md`. Update the overview, relative links and `mkdocs.yml` navigation together.
- Keep chapter overview tables relevant to their content. Always include `Section` and `Summary`; choose additional columns such as `Target Workflow`, `Applied Project` or `Notebook` where useful. Do not force optional columns when they do not add value.
- For reviews, report prioritized findings with file and line, evidence and suggested action. Do not edit. For verification, also check all mappings, heading consistency, navigation and the build. Neither mode runs workflows.

After edits, inspect the diff and build the site from the repository root.

```bash
uv run --frozen mkdocs build --strict
```

Follow `AGENTS.md` for reporting and the workflow recommendation.