# Chapter 04 — CI/CD for Multi-Component Python Projects

- Status: Implemented
- IrisLab branch: `refine-ci-pipelines`
- IrisLab commit: `3a85541625d6a0bbcc44e28a0349a506fdc0aaf3`
- Implementation checked against `6f6b4369cbc117ffe97753f0ea8c9b4fcce7c744`; existing YAML excerpts retain their documented revisions. The strict MkDocs build and rendered chapter checks passed. Reader workflows were not run.

## Learning goal

Help IrisLab contributors trace a change from repository setup to validation and publication. Readers can follow a shared tool pin to its consumer, explain how each workflow combines its checks or release steps, and identify which evidence a local exercise provides.

## Prerequisites

Use Chapter 01's [Dev Container setup](../docs/chapter-01/section-04.md) and Chapter 03's [dependency management](../docs/chapter-03/section-02.md). Retain the existing exercise prerequisites: the local-development container at `/workspace` for catalog and component checks; the integration container and Compose setup for browser and API smoke tests; a full Git clone with tags, root development tools, and a configured release branch for release previews; and the existing Docker and vulnerability-database access for Trivy examples. The Section 01 recipe lookup still supplies the IrisLab Tools version used by Section 03. Feasibility is assessed from source only.

## Section outline

| Section | Title | Learning outcome | IrisLab source |
| --- | --- | --- | --- |
| 01 | GitHub Repository Configuration | Trace reviewer and check requirements for a frontend lockfile change, then follow a shared pin through validation, export, and consumption. | `CONTRIBUTING.md`, `.github/workflows/pr-title.yml`, `pyproject.toml`, `versions.env`, `.github/actions/load-versions/action.yml`, `.github/workflows/scripts/validate-versions.py` |
| 02 | Quality Gates | Match each gate to the problem it catches, predict which checks run, and explain what `ci-ok` aggregates. | `.github/workflows/ci.yml`, `.github/workflows/scripts/quality-gates.sh`, `pyproject.toml`, `.github/workflows/_release_conda.yml` |
| 03 | Integration Tests | Trace the API build inputs and distinguish readiness, browser tests, API smoke tests, and image scans. | `.github/workflows/integration.yml`, `.devcontainer/integration/devcontainer.json`, `compose.yml`, `services/api/Dockerfile`, `services/api/Dockerfile.local`, `tests/e2e/app.spec.mjs`, `tests/load/smoke.yml` |
| 04 | Release and Publish | Explain the version decision, the API's library dependencies, and the difference between component publication and a stack release. | `.github/workflows/release.yml`, `.github/workflows/pr-title.yml`, `.github/workflows/_release_conda.yml`, `.github/workflows/_release_images.yml`, root and component release configuration |
| 05 | Security | Trace the scanner version and distinguish a policy finding from a failed scan. | `.github/workflows/security.yml`, `.github/actions/load-versions/action.yml`, `versions.env`, `CONTRIBUTING.md` |

## Refactor map

| Current page and topic | Action and destination | Reader benefit | Links and anchors affected |
| --- | --- | --- | --- |
| `index.md` — introduction, overview, CI note | Fold Version Handling into the Section 01 summary, remove the Section 06 row, and adjust the introduction to present shared pins as repository setup. Keep the CI note with a source-accurate loader caveat. | Readers find the catalog before its consumers. | Retarget the note's `section-06.md#workflow-results` link to `section-01.md#load-shared-tool-versions`; link the overview topic to `section-01.md#version-handling`. |
| `section-01.md` — repository policy, uv/Poe, and checkout | Keep the existing setup sequence and exercises. Append `## Version Handling` after `## Inspect the Checkout`. | Repository configuration and shared build inputs are taught together. | Retarget `section-02.md#workflow-results` to `section-02.md#aggregate-ci-status`. |
| `section-02.md` — component gates | Add Building Blocks before Target Workflow and standardize YAML input notes. Keep the matrix, component coverage table, `ci-ok` explanation, and local examples. No Workflow Results heading exists in the working copy. | Readers know what each gate checks before following job selection. | Preserve `#changed-paths`, `#run-component-quality-gates`, `#aggregate-ci-status`, and exercise anchors. |
| `section-03.md` — integration stack | Add Building Blocks, standardize input notes, and delete `### Workflow Results` and its contents. | The concepts explain how the stack, tests, and scans fit together before the workflow walkthrough. | The loader link inside the deleted block disappears with it. Keep Chapter 05's incoming `#artillery-playwright-integration`, `#prepare-the-setup`, `#create-the-environment`, and `#run-the-gui-tests` links working. |
| `section-04.md` — component and stack releases | Add Building Blocks; delete `### Workflow Results` and its contents. Keep the current narrative, diagrams, four component tabs, publisher table, and `--print` previews. | Readers see how version decisions, dependency checks, and publication connect before opening the excerpts. | Preserve the page path and surviving anchors; no incoming link to this page's `#workflow-results` was found. |
| `section-05.md` — repository and image scans | Add Building Blocks and standardize loader and Trivy input notes. Keep scan examples and exit-code guidance. No Workflow Results heading exists in the working copy. | Readers distinguish the scan target, policy, and failure signal. | Preserve `#workflow-triggers`, `#trivy-repository-scan`, `#scan-the-repository`, and page links to Sections 03 and 04. |
| `section-06.md` — version catalog, loader, and exercise | Move the surviving lesson under Section 01's `## Version Handling` and remove the standalone file. Remove its Workflow Results block; teach the explicitly requested validation/export distinction beside the loader. | Readers learn where pins originate, what the caller does with them, and what local validation proves. | `#version-handling`, `#load-shared-tool-versions`, and surviving nested topics move to `section-01.md`. Fix the moved Security links from `#workflow-events` to `#workflow-triggers` and from `#interpret-a-trivy-scan` to `#scan-the-repository`. Keep the links to both Changed Paths sections and the Trivy consumer. |
| `mkdocs.yml` — Chapter 04 navigation | Drop `06 · Version Handling`; retain the overview and numbered entries 01–05 in order. | Navigation reflects the five surviving lessons. | The course index still points to the existing chapter overview. |

## Shared section structure

In Sections 02–05, retain the existing introduction and insert `## Building Blocks` immediately before `## Target Workflow`. Explain what the major blocks do and how they interact before ending with a **Building block | What it does | Role in this workflow** summary table. Keep the existing workflow walkthroughs and local practices in order. Section 01 retains its repository-configuration format and has no `## Building Blocks`.

### YAML input notes

Use the exact pattern `` - `{param}` - {description} `` immediately after a YAML fence when it shows relevant inputs, with normal Markdown indentation for the surrounding context. Use actual input names, options, or documented positional arguments. Omit prefixes such as `with.` and generic GitHub Actions keys such as `uses`, `needs`, `run`, `if`, and `with`. A declared action input like `env` is distinct from GitHub's step-level `env` mapping. Do not list generated outputs or environment destinations as inputs. Preserve useful explanations from the old bullets in adjacent prose where the new notes do not cover them. Leave snippets without relevant inputs bare and keep the YAML unchanged.

| YAML excerpt | Inputs to document |
| --- | --- |
| 01 — PR-title events, moved Security events, and moved loader example | No list for either event mapping; `validate` for the loader. |
| 02 — path filter and shared image build | `filters`; then `context`, `build-args`, `tags`, `load`, `cache-from`, and `cache-to` for the build action. |
| 02 — component gate command and `ci-ok` | The script's positional `COMPONENT` argument and relevant Docker options shown (`--rm`, `--user`, `--mount`, `-e`); describe the container environment settings in the `-e` note. No list for the `ci-ok` job excerpt. |
| 03 — integration events | `build_libs`, the declared dispatch input; do not list `on`, `branches`, or `paths`. |
| 03 — production API build-argument lookup | `--locked`, `--only-group` (`dev`), and `-q` where useful for the commands shown. Keep the `GITHUB_ENV`/`IRISLAB_TOOLS_VERSION` export explanation in prose. |
| 03 — Dev Containers CI | `configFile`, `push`, `env`, and `runCmd`. Use prose or named consumer-variable notes for relevant build settings rather than documenting the workflow `env` wrapper. Preserve the distinction between build settings and variables passed into the running shell, the readiness checks, and the fact that GUI failure alone does not suppress the smoke scenario. |
| 04 — four component version-dump tabs | No list: each excerpt selects a named Poe task and supplies no configurable arguments to that task. Keep task flags in the TOML excerpts. |
| 05 — catalog loader and Trivy repository scan | `validate`; then `version`, `scan-type`, `scan-ref`, `scanners`, `severity`, `ignore-unfixed`, `exit-code`, and `format`. |

## Section details

### 01 · GitHub Repository Configuration

- Under `## Version Handling`, keep the motivation and the table comparing `versions.env`, local `.env`, component locks, and release tags. Keep the Security caller explanation, event diagram and changed-path excerpt, the `TRIVY_VERSION=0.76.2` walkthrough and caller YAML, and the local validation and Renovate exercises. Nest the moved headings under Version Handling: use level-three topics for caller context, changed paths, `Load shared tool versions`, and `Run the Commands Locally`; nest `Future Task: Renovate` under the local guidance.
- Beside the loader example, explain that optional Python validation checks assignments, supported and required keys, duplicates, and version formats. Export is a separate step that runs even when validation is disabled; it checks assignment syntax and its allowlist before writing to `GITHUB_ENV` for later steps. A successful local validation is not an export test. Both steps recognize the same nine keys on the pinned revision, including `POETHEPOET_VERSION` and `RATTLER_INDEX_VERSION`; remove the obsolete claim that the tracked catalog fails export. Trace the Trivy value to the workflow's `v` prefix and the manually mirrored local Docker tag.
- Keep the four local Bash examples and cleanup: validate the tracked file, make a temporary copy, append a duplicate pin, validate the copy, and remove it. Update the expected success line to `Validated version catalog (9 required keys): versions.env`, as printed by the pinned script with that argument. **Check:** readers distinguish duplicate-key validation failure from a failure to export a value for a later step.

### 02 · Quality Gates

- Explain path-based selection and the component matrix, the shared Dev Container/uv/Poe setup, Ruff linting for code issues, mypy for static type checks, and pytest for runtime assertions. Explain the additional checks: the Tools native bindings build with CMake before its tests; the API also checks imports and reruns its suite against both libraries from the checkout after testing with installed dependencies; pAIguard and CLI build distributable packages; the separate Conda job uses Pixi/rattler-build to build and test both native outputs on Linux x86-64 and ARM64 without publishing. Explain how `ci-ok` combines path selection, component, and Conda outcomes and tolerates skips.
- End Building Blocks with rows covering those distinct checks and orchestration. Keep the existing component table as the lookup for coverage. Distinguish the API library-compatibility pass from Section 03's full-stack suites. **Check:** readers can name a component's extra checks and explain why an unaffected component can be skipped without blocking branch protection.

### 03 · Integration Tests

- Explain the native AMD64 and ARM64 runners, Dev Containers action, Compose-built services, and the default published libraries vs. `build_libs` source builds. Explain why readiness precedes the Playwright GUI suite and Artillery's browser-authenticated API smoke scenario. Include Trivy as a separate check on locally built images. End with rows linking each block to the evidence it provides.
- Keep the Dockerfile explanation, test journeys, setup, report inspection, and cleanup outside the removed block. **Check:** readers can explain why both modes rebuild the API and which evidence comes from browser assertions versus the API smoke scenario.

### 04 · Release and Publish

- Explain how the Conventional Commit PR title becomes squash-merge history, how Poe and `python-semantic-release` use component configuration and tags to make version decisions, how required library publications gate API versioning, and how the publishers build, scan images, and deliver artifacts. Contrast the separate manual stack release, which records existing component releases. End with rows for these stages and handoffs; keep the existing artifact/destination table in its current subsection.
- Preserve the current release walkthrough, API dependency graph, and local worked example. **Check:** readers can identify what must happen before an API tag and explain why a `--print` preview does not publish anything.

### 05 · Security

- Explain the checkout and catalog loader, the pinned Trivy filesystem scan and its vulnerability and secret scanners, and how severity, fix availability, exit code, and table output affect interpretation. Explain why the weekly run can catch newly reported issues without a code change and distinguish the checkout scan from image scans in workflows that build images. End with rows for the loader, target, scanners, policy, and output.
- Keep the repository and image examples and diagnostic guidance. **Check:** readers can distinguish a completed scan with a matching finding from a scanner or database error.

## Scope boundaries and acceptance checks

- Use the current working-tree chapter as the baseline, including the local Quality Gates and Release edits. Preserve every paragraph and example except for requested deletions, necessary placement/heading and link changes, input-note conversion, and the source corrections in the moved loader lesson. Keep the existing release decisions and leave unrelated local edits intact.
- At implementation, confirm Sections 02–05 alone have exactly one Building Blocks section immediately before Target Workflow, each ending with a summary table. Confirm all Workflow Results headings and their contents are gone and no standalone Section 06 page or navigation entry remains. Do not recreate the deleted results blocks under new names; validation vs. export is the explicit content to retain beside the loader walkthrough.
- Compare YAML fences to the starting pages and the pinned source as needed; check all adjacent lists for the required syntax and real inputs only. Check old and new link targets, Chapter 05's incoming links, merged headings, tabs, and diagrams in a strict MkDocs build after approved implementation. Reader workflows require a separate explicit request.

## Assumptions and open questions

- The merge makes Section 01 longer. Keep its existing setup sequence intact and use the new Version Handling anchor and nested headings for direct access to the moved lesson.
- The link audit covers references in the repository; no redirect is proposed for the retired Section 06 URL. Existing source links outside the moved loader lesson are retained where they still support the current text.
