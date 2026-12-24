# IrisLab documentation

Write documentation and project instructions in English. Load `irislab-docs`
before planning, editing or reviewing `docs/` or `mkdocs.yml`. Use the current
chapter files for layout and the selected IrisLab revision for technical facts.

Only explicit `/docs-test` and `/docs-fix` requests authorize running a reader
workflow. Load `irislab-workflow` for those commands. Never run reader steps on
the host, during an edit, or as part of a build or review. Static source checks
and the MkDocs build are separate from workflow execution.

After ordinary documentation edits, recommend `/docs-test <scope>` for a check
or `/docs-fix <scope>` for likely workflow errors. Ask which command the user
wants to run, including a skip option. For prose-only changes recommend skipping.
Wait for an explicit command. Do not prompt again after a test or fix.

Report results in chat in a short Markdown table with scope, status and the
main change or blocker. Distinguish static checks from executed workflows.
Keep generated snapshots, logs and test data out of Git.
