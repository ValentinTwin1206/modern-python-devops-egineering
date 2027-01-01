# Chapter 04 — Read the configuration behind each CI decision

- Status: Implemented
- IrisLab branch: `refine-ci-pipelines`
- IrisLab commit: `b4619753d607f8c9852e42d2a16ff73ab61db362` (local repository)

## Learning goal and prerequisites

A contributor should be able to predict whether a change starts a workflow, which jobs it selects, what gets built, and what evidence a local check can reproduce. The current chapter already separates hosted results from local practice. Its tables summarize decisions but hide where they are made; in particular, the integration lesson jumps from a matrix to browser tests without following the API build through Compose. This revision puts the source next to each decision.

Use Chapter 01's Dev Container setup and Chapter 03's dependency-management lesson as prerequisites. Use `docs/chapter-03/section-04.md` as the **presentation** reference: introduce a workflow, draw a left-to-right trigger diagram, show one coherent source excerpt, then explain the inputs that matter. Do not import the cache benchmark or its exercises.

## Section outline and refactor map

Keep all six page paths, titles and navigation entries. No merges or renumbering. The two quality gates have different triggers and results: keep `ci.yml` alone in Section 02, with **no mention of `security.yml` there**; the repository scan belongs in Section 05.

| Current page → destination | Proposed change | What the reader can verify |
| --- | --- | --- |
| `index.md` → same | Keep the six links, introduction and version-loader caveat. Extend the integration outcome to include identifying the API build inputs. | Choose the appropriate lesson for a failed check. |
| `section-01.md` → same | Retain the repository-configuration outline below, outside the workflow template. | Separate tracked policy, proposed files and GitHub settings. |
| `section-02.md` → same | Replace event and filter tables; reconnect matrix selection, execution and summary to the actual YAML. | Predict jobs for a library change and locate its component report. |
| `section-03.md` → same | Replace trigger tables; add the action → Dev Container → Compose → Dockerfile path before readiness and tests. | Identify what each architecture builds and which library versions it tests. |
| `section-04.md` → same | Replace the event table; distinguish starting a run, selecting a release job and selecting a version. | Explain component vs. stack releases using a read-only preview. |
| `section-05.md` → same | Replace the event table and isolated input fragments with diagram and complete scan step. | Interpret a completed scan separately from failure before scanning. |
| `section-06.md` → same | Draw the caller and the composite action separately; relate export failure to the catalog exercise. | Explain why local validation succeeds even though the hosted loader rejects a key. |

## Shared section structure (02–06)

```markdown
## Introduction
## Target Workflow
## Workflow Design
### Workflow Triggers
#### Workflow Events
#### Changed Paths
### Workflow Steps
### Workflow Results
### Run the Commands Locally
```

- **Target Workflow:** One paragraph of 3–4 sentences, no table. Link the pinned workflow by filename, explain what it does and why its result matters in IrisLab. In 06 name a real caller, not a fictional version-management workflow.
- **Workflow Events:** One paragraph of 4–5 sentences followed by one Mermaid `flowchart LR`; no table. Label actual events, PR base vs. pushed branch, relevant dispatch inputs and job guards. Draw an event edge to the workflow and a separate edge to its selected job when the distinction matters. Show only configured events; do not give non-triggers active arrows.
- **Changed Paths:** One paragraph of 3–4 sentences followed by **one** fenced `yaml` excerpt; no table. Use the exact source unit identified below. Distinguish workflow-level `paths`/`paths-ignore`, job-level filtering, and version selection from commit history. No reviewed workflow here uses `paths-ignore`. When no path filter exists, show the caller's actual `on:` configuration as evidence; never invent an empty filter or make a scan target look like a trigger.
- **Workflow Steps:** Introduce the decision, give one representative coherent YAML unit in one fence, then immediately explain the relevant `needs`, `if`, `uses`, `with`, `env`, `run` or outputs in concise bullets. Use actual job/step names as level-four headings where helpful. Preserve pinned action versions, indentation and multiline expressions. Do not split one step into disconnected fragments, splice noncontiguous lines into apparent source, or turn embedded `run:`/`runCmd:` into terminal instructions. Choose fewer complete examples rather than reproducing entire pipelines.
- **Workflow Results / Run the Commands Locally:** Explain hosted status, skips, artifacts and early failures first. Put reader commands only in the local subsection, with prerequisites, starting directory, expected evidence and cleanup. GitHub review requirements, dispatch, matrix runners, secrets, artifact upload and publication are not local results.

## Section details

### 01 · GitHub Repository Configuration

Keep the existing six topic headings in order; the frontend lockfile PR is the running example:

1. **Follow a Frontend Lockfile Change:** `CONTRIBUTING.md` documents short-lived branches, a valid title, one review, green `ci-ok` and squash merge. `pr-title.yml` checks `opened`, `edited`, `reopened` and `synchronize`, without a base-branch filter. Explain why editing just the title matters to release history.
2. **Request Reviewers with CODEOWNERS:** No ownership file is tracked. Keep a proposed base-branch rule and placeholder team with write access; distinguish requesting review from requiring owner approval.
3. **Protect `main` on GitHub:** Map the documented policy to rulesets/branch protection, the stable required check and squash-merge settings. A checkout does not establish current enforcement.
4. **Guide the PR Description with a Template:** No repository PR template is tracked. Keep the proposed `.github/pull_request_template.md` prompts for change scope, component locks and test evidence; a template does not enforce a check.
5. **Locate the uv Environments and Poe Tasks:** Root `pyproject.toml` is a non-package development project (`package = false`), with editable `[tool.uv.sources]` for API, frontend and pAIguard. It is **not a uv workspace**. Root and four uv components (API, frontend, pAIguard, CLI) have separate locks; root provides Poe and shared tool settings. IrisLab Tools uses Conda/CMake; the API combines Conda and uv.
6. **Inspect the Checkout:** In a Git clone at `/workspace` in the local-development container, inspect tracked files and run `uv run --locked --only-group dev poe irislab-tools-version`. Expect recipe version `0.2.0` at this revision; carry that value to the API build in 03.

### 02 · Quality Gates — `ci.yml`

- **Events and paths:** Diagram PR targeting `main` and push to `main` → workflow → `changes`; manual dispatch → all five component gates and the separate Conda check. No event-level path filter. Under Changed Paths show the entire **Filter paths** step from `ci.yml` in one block, including its non-dispatch guard, pinned `dorny/paths-filter`, `tooling: &tooling`, all five component filters and `irislab-conda`. Preserve the literal path lists and aliases. Contrast `libs/paiguard/src/` (pAIguard + API) with root `README.md` (no component) and root `uv.lock` (all five, not automatically Conda).
- **Steps/results:** Use **Build the matrix of changed components**, **Run component quality gates**, and the `ci-ok` job including its failure step as coherent examples. Explain removal of non-component names from the matrix, how `COMPONENT` reaches the shared script, why the API checks published and checkout libraries, and why skipped jobs need not fail the summary. Retain the separate native Conda build/test and per-component JUnit artifacts.
- **Local check:** At `/workspace` in the local-development container with uv and package-index access, `bash .github/workflows/scripts/quality-gates.sh paiguard` runs setup, lint, types, tests and build. Expect the pass message and `ci-artifacts/paiguard-unit.xml`. Compare `uv run poe paiguard-lint` (lint only, no new test report or hosted status).

### 03 · Integration Tests — `integration.yml`

- **Events and paths:** Diagram PR targeting `main` or push to `main` through a matching-path decision, plus manual dispatch bypassing that decision, then the two native runners. Copy `integration.yml`'s `on:` mapping in one block: identical native `paths` under PR and push, plus `workflow_dispatch.inputs.build_libs` (boolean, default false). The ten matches are `services/**`, `libs/**`, `config/**`, `tests/**`, `.devcontainer/**`, `compose.yml`, `.github/actions/load-versions/action.yml`, `.env.example`, `versions.env`, `.github/workflows/integration.yml`. Any match selects the full matrix; this is not `dorny/paths-filter`.
- **Read the production API build argument:** Explain the root dev-group sync and Poe recipe lookup; the step exports `IRISLAB_TOOLS_VERSION` via `GITHUB_ENV` for the later Compose build. This value selects a library package, not the API image version.
- **Build, run and test the stack:** Keep the real `devcontainers/ci` step together, including its `env`, `with.configFile`, `push: never` and `runCmd`. Follow it with parameter bullets, then link to `.devcontainer/integration/devcontainer.json`: `dockerComposeFile: ../../compose.yml`, attached `service: devcontainer`, `workspaceFolder: /workspace`, and `runServices` including `backend`, `frontend`, identity, database and monitoring services. Distinguish the container executing the tests from the services under test.
- **Answer “is the API rebuilt?”** Trace root `compose.yml` → `services.backend.build` (context `./services/api`, `dockerfile: ${IRISLAB_API_DOCKERFILE:-Dockerfile}`, build args, `additional_contexts.libs: ./libs`). On a fresh architecture runner that reaches stack startup, Compose builds the backend image from this checkout and starts it; it does not just pull a released API image. The frontend has its own build context. `push: never` disables publication, not building; the configuration does not require an uncached rebuild of every layer.
- **Which Dockerfile?** The action step sets `IRISLAB_API_PLATFORM` to `linux/${{ matrix.arch }}` and `IRISLAB_API_DOCKERFILE` to `${{ inputs.build_libs && 'Dockerfile.local' || 'Dockerfile' }}`. Normal PR/push and default dispatch use `services/api/Dockerfile`, which installs published IrisLab Tools and pAIguard dependencies. Only dispatch with `build_libs: true` selects `services/api/Dockerfile.local`, which copies from the named `libs` context and builds Conda packages and the pAIguard wheel from source. Both paths build the **API**; the switch changes where its **libraries** come from. A change under `libs/**` triggers integration but does not turn on `build_libs`.
- **Results:** Explain readiness before both suites; a GUI failure still allows smoke to run. Preserve the Playwright login/upload/gallery journey and Artillery's browser login followed by an authenticated API upload. Explain conditional scans of locally built images even after stack failure if present, and per-architecture Playwright artifacts. Separate configured behavior from an observed run: failure in the version loader precedes any build.
- **Local check:** From the host clone root, require Docker/Compose 2.38+, Dev Containers, about 20 GB, free ports, matching example dev credentials, `IRISLAB_TOOLS_VERSION` and `INSTALL_PLAYWRIGHT_BROWSERS=1`. Open **IrisLab (CI)**; the hooks prepare missing dev configuration and npm dependencies. From `/workspace` check `curl -fsS http://backend:8080/health/ready` and `curl -fsS http://frontend:8501/_stcore/health`, then `npm --prefix .devcontainer run gui-test` and `npm --prefix .devcontainer run smoke-test`. Expect passing Chromium assertions and one completed virtual user with zero failures. Retain gateway troubleshooting, local report inspection and host cleanup. One stack exercises one architecture.

### 04 · Release — `release.yml`

- **Events and paths:** Diagram push to `main` → `version-dump` unless head message starts `chore(release)`; dispatch with required string `version` → `release-stack` only on `refs/heads/main`. No PR or tag trigger. For Changed Paths show the complete `on:` declaration: no native filter or `dorny`. Component paths and Conventional Commit types since each component's last tag influence version decisions *inside* the run, not whether GitHub starts it.
- **Steps/results:** Use the coherent `version-api` dependency/guard mapping (`needs` together with its multiline `if`) and a complete reusable image publication job such as `publish-api`. Explain library availability before API pin/lock updates, library-induced patch vs. larger API bump, independent frontend, PyPI, prefix.dev, scanned Docker images and conditional Launchpad publication despite stale contributor prose. Explain the guarded manual stack release: reachable tags and CLI skill ZIP, no republishing. Keep protected refs, secrets, signing and publication hosted.
- **Local check — previews only:** Root of a full clone with history and tags on a configured release branch, with uv and the root Poe tools. Compare `uv run poe irislab-api-version-dump --print` and `uv run poe irislab-tools-version-dump --print`. Expect history-dependent version decisions, not updates to refs or artifacts. Use the existing API-only fix example on an unsupported branch or exported tree. No bare release task, tag push, dispatch or publication exercise.

### 05 · Security — `security.yml`

- **Events and paths:** Diagram PR targeting `main`, push to `main`, Monday 05:00 UTC (`0 5 * * 1`) and manual dispatch → `trivy-fs`. Changed Paths shows the complete `on:` mapping: no path restriction. A schedule can find new issues without a commit; `scan-ref: .` sets the checkout scan target, not an event filter.
- **Steps/results:** Use the complete **Load shared tool versions** and **Trivy repository scan** steps as separate examples. Explain the pinned action vs. catalog-selected scanner, `fs`, `vuln,secret`, `CRITICAL`, `ignore-unfixed`, exit code 1. Distinguish no matching findings, a policy match, scanner/database failure and no scan after loader failure. Image scans run where images are built.
- **Local check:** At the clean checkout root on the Docker host with database access, use the contributor guide's `docker run --rm -v "$PWD:/src" aquasec/trivy:0.76.2 fs --scanners vuln,secret --severity CRITICAL --ignore-unfixed --exit-code 1 /src`. Expect zero on a completed scan without matches, one for a policy match; read diagnostics before interpreting nonzero. Keep the optional Docker-socket image scan only for an available local image tag. A different database or untracked files can change the result.

### 06 · Version Handling — `versions.env`, loader and future Renovate task

- **Events and paths:** Use `security.yml` as caller. Diagram its four actual events → `trivy-fs` → composite `load-versions`; no event points directly at the action. In Changed Paths show this caller's actual `on:` mapping in one YAML block and explain that no catalog edit is required to invoke the loader. Refer back to 02/03 for other callers' path decisions rather than repeating their filters.
- **Steps/results:** Use the caller's whole **Load shared tool versions** step with parameter bullets. Trace `TRIVY_VERSION` through `versions.env`, the composite action's `GITHUB_ENV` export and the scan's `v` prefix; link to 05's complete consumer step instead of repeating it. Distinguish pins, `.env`, component locks and release tags. The validator requires nine keys; the seven-key export allowlist rejects `POETHEPOET_VERSION` and also omits `RATTLER_INDEX_VERSION`. Skipping optional validation does not skip export.
- **Local check:** Python 3 at `/workspace` in the development container: `python3 .github/workflows/scripts/validate-versions.py versions.env` should print `Validated version catalog: versions.env` and exit zero. Validate a temporary copy with a duplicate key, expect a diagnostic and exit one, then remove the copy. Neither check tests export or synchronizes mirrors. Keep **Future Task: Renovate** as a proposed grouped pin-and-mirror PR; no tracked Renovate configuration establishes active automation.

## Links, acceptance checks and scope

- Preserve the current overview and nav order; no filename or nav label change is needed. Preserve `#workflow-events`, `#changed-paths`, `#workflow-results`, 05's `#interpret-a-trivy-scan`, and 03's `#artillery-playwright-integration`, `#prepare-the-setup`, `#create-the-environment`, `#run-the-gui-tests` and `#run-the-smoke-test`. Check incoming Chapter 05 links and the overview's loader link when implementing.
- Check each page's sentence counts, diagram edges, fence counts, absence of tables in the three specified subsections, and bullets immediately following each Workflow Steps excerpt. Compare YAML to the pinned files; check that release previews retain `--print`. Verify 03 with two cases: a PR changing only `libs/paiguard/` and a dispatch with `build_libs: true` should select different library inputs but both build the backend. Preserve local exercises and result/troubleshooting anchors.
- Main tradeoff: the CI filter and integration action excerpts are long. Keep them intact where splitting would hide the decision, then explain just the parameters readers need. Use links for secondary steps. After approved implementation, verify rendered diagrams/anchors and run the strict MkDocs build. No reader commands, hosted workflows or releases are needed to review this plan.
- Implementation verified against the pinned checkout: 15 YAML excerpts matched their source workflows, the strict MkDocs build passed, and the generated HTML contained the five Mermaid blocks and the expected chapter link targets. Reader workflows were not run.
