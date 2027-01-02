# Chapter 05 — AI-Assisted Software Engineering

- Status: Approved
- IrisLab branch: `refine-ci-pipelines`
- IrisLab commit: `b4619753d607f8c9852e42d2a16ff73ab61db362`

## Learning goal

Developers extend their existing workspace with two coding agents, verify a read-only tool call in each and take one of two customer requests through investigation, specification, implementation, testing and independent review. They distinguish a model suggestion from evidence and decide whether the customer’s criteria are met.

## Prerequisites

Reuse [Chapter 01’s Compose workspace](../docs/chapter-01/section-04.md#development-workflow) and [Chapter 04’s test setup](../docs/chapter-04/section-03.md#prepare-the-setup). Assume VS Code, Remote Development, Docker Desktop and a working Dev Container. Introduce account, provider and service permissions where first needed. Keep setup separate from the two issue tracks so readers configure it once.

## Section outline

| Section | Title | Learning outcome | IrisLab source |
| --- | --- | --- | --- |
| 01 | AI Workplace | Trace one request through both clients and check its permissions and cost. | `.devcontainer/devcontainer.json`, `.devcontainer/Dockerfile`, `compose.yml` |
| 02 | AI-Assisted Analyzation | Reproduce one issue and hand off a checked report. | `services/api/src/irislab_api/api/routes/analysis.py`, `services/frontend/dashboard.py`, `tests/load/history.yml` |
| 03 | Specification-Driven Development | Convert evidence into approved, ordered tasks. | `CONTRIBUTING.md`, `services/api/src/irislab_api/services/analysis.py`, `services/frontend/api/client.py` |
| 04 | AI-Assisted Implementation | Review a scoped change against its task and tests. | `services/api/tests/test_api.py`, `services/frontend/dashboard.py`, `clients/cli/skills/irislab-cli/` |
| 05 | AI-Assisted Testing | Compare before and after results under the same conditions. | `tests/playwright.config.mjs`, `tests/e2e/app.spec.mjs`, `tests/load/helpers/performance-flow.cjs`, `services/api/tests/test_metrics_middleware.py` |
| 06 | AI-Assisted Code Review | Resolve findings and present acceptance evidence. | `CONTRIBUTING.md`, `tests/README.md`, changes on the reader’s branch |

## Refactor map

| Current page and topic | Action and destination | Reader benefit | Links and anchors affected |
| --- | --- | --- | --- |
| Index and navigation | Keep index path and Bonus 04; update introduction, summaries, tags and six numbered entries in `mkdocs.yml`. | Setup precedes investigation. | All five section links shift by one; add 01. |
| New 01 | Reuse old 01 opening and decision table, assistant and MCP concepts, old 03 generic definitions and brief tool introductions from 02, 04 and 05. | One reference for shared concepts and setup. | Link from later pages to the relevant concept or workflow, not back to a project example. |
| 01 Introduction to AI-SDLC | Move both issues, reports, project layout, MCP mappings, prompts, manual checks and handoff to 02. Add Architect before use. | No dependency on future setup. | Preserve `#applied-project`, `#analyse-the-issue`, `#reproduce-the-issue`, `#summarize-the-findings`, `#history-response-size`, `#check-dashboard-pagination` and manual checks; retarget setup links. |
| 02 Specification-Driven Development | Move to 03; retain Spec Kit setup, decisions, tradeoffs and checks. | Use verified findings rather than restarting analysis. | `#break-the-plan-into-tasks` moves to 03; point verification ahead to 05. |
| 03 AI-Assisted Implementation | Move to 04; extract Architect to 02 and Reviewer to 06. Keep Developer, project skills, contribution guide and frontend guidance. | Roles appear with their first task; remove circular setup and duplicated definitions. | Split `#custom-agents` and `#configure-custom-agents` links by role. Preserve `#agent-skills` and `#implement-tasks-sequentially`. |
| 04 AI-Assisted Testing | Move to 05; keep test agent installation, automation and verification. | Compare against the same baseline. | `#playwright-test-agents`, `#verify-the-change`; refer to 02 for queries and 04 for skills. |
| 05 AI-Assisted Code Review | Move to 06; add Reviewer before use and retain independent human review, Alibaba setup and acceptance. | Separate review from implementation context. | Link assigned issue to 02, evidence to 05 and Reviewer locally. |
| Incoming references | Update four links in `docs/chapter-bonus/bonus-04.md` to 02 and 05; reconcile obsolete ten-section references and broken Grafana target in `ai-sdlc-docu.md`. | Avoid valid URLs that now point to the wrong lesson. | Check numbered prose, example comments, URLs and fragments together. Leave other chapters’ numbering alone. |

## Shared section structure

Use a short goal and prerequisites, **Applied Project**, **Building Blocks**, then **Development Workflow** with observable checks. In 01 the workplace is the applied project. In 02–06 retain the two issue tabs and teach only project decisions, configuration and use. Keep each sequential step visible; use the existing Material `pymdownx.tabbed` alternate style for genuine alternatives, with four spaces of additional indentation for nested lists and fences.

## Section details

### Section 01 — AI Workplace

- **From Development Workplace to AI Workplace:** retain the iterative AI-SDLC stages and human decisions. Trace VS Code through Remote Development to `/workspace`, the Compose services and Docker Desktop. Contrast manually collecting evidence with a harness supplying scoped context and approved tools. Explain the choice of Copilot in VS Code and OpenCode in the integrated terminal as limiting supported workflows, not a claim that Codex or Claude Code cannot use containers.
- **Harness and Model**, **Assistants and Coding Agents**, **Instructions, Skills, and Custom Agents**, **MCP and the Gateway**, **Tokens and Costs**: follow one generic documentation lookup. For each show the problem, mechanism, integration, minimal example and lifecycle use. Distinguish model inference from tool execution, persistent rules from reusable procedures and role permissions, context length from billed usage. Compare a focused request with sending a whole log. Map Spec Kit to planning, Playwright agents to browser testing and Alibaba Open Code Review to diff review, distinct from OpenCode.
- **Choose a Plan and Connect the Clients:** compare [Copilot plans](https://docs.github.com/en/copilot/get-started/plans) by eligibility, agent features, models, credits and organization controls. Cover sign-in, activation, completions, chat, approvals and usage checks. Show OpenCode installation, provider login, model choice and billing separately. Do not assume shared credentials.
- **Set Up Docker MCP Gateway:** use only Docker Desktop’s [MCP Toolkit](https://docs.docker.com/ai/mcp-catalog-and-toolkit/mcp-gateway/). Enable it, create/select a profile, add GitHub, Grafana, MongoDB and optional Context7, explain image retrieval and on-demand startup, scope credentials outside Git, inspect tools and disable unused servers. Link Bonus 04 for service details without making an IrisLab role a prerequisite.
- **Connect the Clients:** show complete, version-specific examples in [VS Code / Copilot](https://code.visualstudio.com/docs/agent-customization/mcp-servers) and [OpenCode](https://opencode.ai/docs/mcp-servers/) tabs. Identify where each client runs and reads configuration, gateway profile, transport, permissions and verification. Never assume identical schemas. Show shared steps once; ask readers to check both clients.
- **Create an Instruction, a Skill, and a Custom Agent:** use temporary generic examples, one rule, one named procedure and one read-only role. Show location, file structure, discovery, invocation and cleanup without overwriting user files. Use separate tabs only for different formats.
- **Verify the Workplace:** number dependent steps, use bullets for individual actions, and place location, prerequisite, configuration or command, expected result and check together. Inspect an actual read-only tool call and its source in each client; a plausible chat answer is insufficient.

### Section 02 — AI-Assisted Analyzation

- **Configure and Use the Architect:** move the complete role example and its setup from old 03. The snapshot contains workflows and actions, not the proposed roles. Create the role before selecting it, map read-only GitHub, MongoDB and Grafana tools, verify the cited route and separate assumptions from observations. Defer specification checks and optional Developer handoff until those artifacts exist.
- **Analyse the Issue**, **Reproduce the Issue**, **Summarize the Findings**: preserve both reports and manual alternatives. Use the regular coding agent for a reviewed reproduction test only, not the later Developer role requiring approved tasks. Compare the existing history scenario with the proposed repeated-read test. Keep baseline Playwright distinct from Playwright Test Agents.
- Check: record account-scoped measurements or the missing inline navigation, plus reproduction steps, questions and a reviewed prompt for 03. Never treat example results as measurements.

### Section 03 — Specification-Driven Development

- **Configure Spec Kit**, **Set the Constitution**, **Create the Specification**, **Clarify Open Questions**, **Plan the Change**, **Check the Requirements**, **Break the Plan into Tasks**, **Check for Consistency**. Feed the reviewed prompt into the specification. Distinguish generated artifacts from upstream files. Keep optional implementation and verification commands distinct from the course path.
- Check: approve ordered task IDs against compatibility and ownership or dashboard-only pagination with unchanged History and totals. Do not implement twice.

### Section 04 — AI-Assisted Implementation

- **Contribution Guide**, **Configure the Developer**, **Agent Skills**, **Frontend Instructions**, **Implement Tasks Sequentially**, **Mark Completed Tasks**, **Prepare for Testing**. Keep explicit approval, optional handoff and manual fallback. Preserve the three skill examples, API constraints, frontend rules/design comparison and task checks. Link to Architect instead of repeating its definition.
- Check: compare the approved diff and tests; retain the original failure and passing run. Leave performance T003 open for 05.

### Section 05 — AI-Assisted Testing

- **Install Playwright Agents**, **Configure in VS Code**, **Automate the Checks**, **Plan the Browser Test**, **Generate and Run the Browser Test**, **Verify the Change**. Retain pytest and ownership checks, Planner/Generator/Healer safeguards, Artillery intervals and Grafana queries.
- Check: distinguish bytes from handling time; alternatively verify 5/5/2 rows, navigation boundaries, unchanged totals and full History. Save evidence for review.

### Section 06 — AI-Assisted Code Review

- **Configure the Reviewer**, **Configure the Tool**, **Review Changes Independently**, **Review the Branch**, **Confirm Customer Acceptance**. Move the read-only role here. Retain Alibaba `ocr` installation, configuration, review scope and human decisions.
- Check: verify findings against the diff and tests, document omissions and request customer confirmation against the original issue.

## Scope boundaries

Do not reinstall the base environment, add parallel infrastructure or edit IrisLab. Keep project tools in their sections. Check the diff against this map, run `uv run --frozen mkdocs build --strict`, verify destinations and anchors including repository notes, and inspect rendered tabs, lists and code. Reader workflows require a separate explicit request.

## Assumptions and open questions

- **Baseline correction across 02–06:** `app.py` calls `dashboard.py`; `render_dashboard()` shows five rows under Recent analyses but all rows in History. Scope the request to paging in place. Use `dashboard_stats(history)` and `render_cards()`, not `render_metrics()`. Preserve the existing History view. The API still reads GridFS and encodes each image in `_history_item()`.
- **Connectivity:** the Dev Container includes Node, Artillery and Playwright, with browser installation conditional. It does not declare a Docker socket mount for the development service. Verify a supported Desktop-managed connection for each execution location before publishing examples. Do not invent a gateway URL, expose a socket or equate host and container loopback. Report unsupported combinations.