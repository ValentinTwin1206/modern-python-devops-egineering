# IrisLab documentation

This repository uses MkDocs to publish course materials based on IrisLab.
See `CONTRIBUTING.md` for prerequisites and available commands.

Write documentation and project instructions in English. If a required skill
cannot be loaded, stop the affected task and report the blocker.

## Documentation

Load `irislab-docs` before planning, editing or reviewing `docs/` or
`mkdocs.yml`. Follow existing chapters for layout and use the IrisLab
revision selected by the skill for technical facts.

## Reader workflows

Run reader steps only when the user explicitly requests `/docs-test` or
`/docs-fix`. Load `irislab-workflow` for both commands. For `/docs-fix`,
also load `irislab-docs` and retest after correcting verified errors.

Run reader steps only inside a fresh IrisLab Dev Container, never on the
host. Do not run them while editing files or as part of a review, static
source check or MkDocs build.

## After documentation edits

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
