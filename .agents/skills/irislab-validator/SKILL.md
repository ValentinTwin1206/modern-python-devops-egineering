---
name: irislab-validator
description: Use only for explicit /docs-test or /docs-fix requests to reproduce reader workflows in a local IrisLab Dev Container.
---

# Reproduce the reader's workflow

Require a specific page or chapter relative to `docs/`. Ask if missing.
Test mode is read-only for tracked files. Only in fix mode, load
`irislab-writer` to automatically correct verified documentation defects.

1. Pin one snapshot using `../../references/irislab-source.md` beside this skill.
   Read all scoped pages in course order, linked
   prerequisites and expected results. Identify the initial directory, required
   files, shell state, platform, alternatives and cleanup. Inspect the selected
   Dev Container config, hooks and Compose mounts. Host orchestration is limited
   to provisioning and removing the test environment. Block host-only steps,
   publishing, real account changes and operations on shared resources. Do not
   expose host credentials or mount a host Docker socket for reader commands.
2. Prepare a temporary Bash script under `.work/` per independent path. Review
   each step. Include documented commands verbatim in order, preserving shell
   state. Include required file creation and manual edits from the prose.
   Never execute arbitrary fences, sample outputs or multiple alternatives as
   one sequence. Print page/step markers without secrets. Keep diagnostic
   assertions distinct from reader steps. Do not silently supply missing steps.
3. Run the script only through the helper from the repository root. Replace both
   paths with the actual snapshot and script. Allow time for image builds.

   ```bash
   python3 scripts/irislab.py run .work/irislab-SNAPSHOT .work/steps.sh
   ```

   Use `--integration` for the full-stack configuration. Each call uses a fresh
   copy, the example environment if present, scoped container names and an
   isolated Compose project. These are harness setup, not verified reader steps.
   If those changes mask a prerequisite, report it. On port conflicts, missing
   tools, unsupported platform or unavailable nested Docker, report blocked.
   Never switch to the host or stop another stack. Report cleanup failures with
   the printed project ID. Delete only this task's temporary files afterwards.
4. Assert observable results such as artifact contents, interpreter paths,
   service readiness and expected HTTP responses. Poll with bounded retries.
   Bound streaming commands and check their output before accepting a timeout.
   Mark unsupported manual or interactive steps as untested. Check cleanup last.
5. On failure, distinguish missing instructions, incorrect order or commands
   from upstream and environment failures. In fix mode, apply minimal English
   documentation corrections following the chapter style, regenerate the script
   from the page and replay from scratch at the same SHA. Stop after three
   correction cycles or if blocked. Never alter IrisLab to obtain a pass.
   Inspect the diff and run the strict MkDocs build after corrections.

Report a short chat table with page/path, status and first failed step or
verified result. Include branch and short SHA, corrections and retest outcome.
Use passed only for paths actually completed. Distinguish failed, blocked and
untested paths. Do not prompt for another run.
