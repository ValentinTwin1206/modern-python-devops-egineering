# IrisLab documentation

This repository uses MkDocs to publish course materials based on IrisLab.
See `CONTRIBUTING.md` for prerequisites and available commands.

Write documentation and project instructions in English. If a required skill
cannot be loaded, stop the affected task and report the blocker.

## Documentation

Load `irislab-planner` for chapter outlines, structural refactors and approvals.
Save creation plans in `plans/plan-chapter-NN.md` and refactor plans in
`plans/refactor-chapter-NN.md`. Require explicit approval of the current plan
before creating or restructuring a chapter. `/docs-refactor` plans by default;
only `--apply` hands an approved refactor to the writer. Routine section edits
and source synchronization need no plan.

Load `irislab-writer` to write, review or statically verify `docs/` or
`mkdocs.yml`. Follow the approved layout or existing chapter conventions. All three skills share
`.opencode/references/irislab-source.md` and one IrisLab snapshot per task.

## Reader workflows

Run reader steps only when the user explicitly requests `/docs-test` or
`/docs-fix`. Load `irislab-validator` for both commands. For `/docs-fix`,
also load `irislab-writer` and retest after correcting verified errors.

Run reader steps only inside a fresh IrisLab Dev Container, never on the
host. Do not run them while editing files or as part of a review, static
source check or MkDocs build.

## After editing course pages or navigation

Ask the user to choose `/docs-test <scope>`, `/docs-fix <scope>` or skip.
Use paths relative to `docs/` for `<scope>`. Recommend one option:

- Skip for prose-only changes.
- `/docs-fix` if you suspect a workflow error.
- `/docs-test` for other changes to reader instructions.

Wait for an explicit command before running reader steps. Do not prompt
again after `/docs-test` or `/docs-fix`.

## Reporting

Report documentation results in chat in a short Markdown table with scope,
status and the main change or blocker. Distinguish static checks and MkDocs
builds from executed reader workflows.

Keep generated snapshots, logs and test data out of Git.
