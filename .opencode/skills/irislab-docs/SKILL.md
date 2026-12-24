---
name: irislab-docs
description: Use when planning, evaluating, creating, synchronizing, fixing or reviewing IrisLab chapters, section-*.md files, code blocks and MkDocs navigation.
---

# Maintain IrisLab documentation

Read `references/style.md` beside this file. Resolve paths relative to `docs/`.
Read the chapter index, sibling headings and the complete affected pages. Check
linked prerequisites and the navigation in `mkdocs.yml` before editing.

## Compare with IrisLab

From the documentation root, obtain one pinned source snapshot per task.

```bash
python3 scripts/irislab.py snapshot
```

Use `--local PATH` only on explicit request. The helper selects the matching
branch or `main` and prints the snapshot path and commit. Reuse that snapshot
through fixes and retests. If unavailable, report the blocker rather than
guessing. Treat the snapshot as read-only reference material.

Map full files by their links, titles and surrounding prose. Compare each block
to the original after removing only Markdown nesting indentation. Copy complete
files verbatim, including comments, then check the resulting block against the
source. Preserve intentional excerpts and teaching examples as such. Flag
ambiguous mappings. Check paths, flags, dependencies, outputs, links and related
explanations across the requested scope. Never edit the upstream repository.

## Evaluate an outline

Accept a topic, a pasted draft or a file. Compare it with the existing course
and the pinned implementation. Identify the audience, prerequisites and final
observable result. Check ordering, duplication, missing concepts, workload and
whether each exercise can be reproduced in the Dev Container. Mark assumptions.

Return a compact table of ordered sections, learning outcomes, IrisLab evidence
and proposed changes. Suggest one shared heading sequence and explain the most
important tradeoff. Ask which changes to adopt. Keep this step read-only for
tracked files. Do not create pages from an outline review.

## Edit or review

- For a new chapter, use an approved outline or evaluate one and ask for a
  decision first. Start with `templates/chapter.md` and adapt the section
  template once to the topic. Reuse that structure throughout the chapter.
- For existing chapters, infer fixed headings and topic-specific slots from
  siblings. Match heading levels, order and terminology. Report conflicting
  patterns rather than silently restructuring unrelated pages.
- Use `chapter-NN/index.md` and `section-NN.md` with the next unused number.
  Update the overview, relative links and `mkdocs.yml` navigation together.
- For reviews, report prioritized findings with file and line, evidence and
  suggested action. Do not edit. For verification, also check all mappings,
  heading consistency, navigation and the build. Neither mode runs workflows.

After edits, inspect the diff and build the site from the repository root.

```bash
uv run --frozen mkdocs build --strict
```

Report the source branch and short SHA when used. Follow `AGENTS.md` for the
workflow recommendation. Remove the task's snapshot once no longer needed.
