# AI-Assisted Implementation

AI-assisted implementation starts with a clear task and an understanding of how the application works today. In this section, you’ll use the previous [plan](./section-05.md) to guide an AI coding assistant as you identify what to reuse, work through one task at a time, and review each change against the specification.

## Applied Project

Revisit your [assigned issue](./section-01.md#applied-project) and check [IrisLab Issues](https://github.com/ValentinTwin1206/irislab-compose-project/issues) for new comments since you wrote the specification. Follow the same task throughout this section.

=== "Task 1"

	**Bug report: Slow API responses**

	Let clients browse filtered results without downloading pictures and request one original separately. Keep the default API response and the dashboard unchanged.

=== "Task 2"

	**Feature request: Dashboard pagination**

	Let users browse five results at a time with **Next** and **Previous**. Keep the API unchanged and calculate dashboard totals from the full history.

You’ll use five [building blocks](#building-blocks) to implement the feature:

1. **Spec Kit tasks** set the order of work.
2. The **contribution guide** explains how to work on a feature branch.
3. **Project instructions** guide implementation and protect existing clients.
4. **Custom agents** divide the work between investigation, planning, implementation, and review.
5. **Agent skills** help you assess the issue, trace the data, and check the evidence.

### Project Layout

The following tree shows the main files and folders used in this walkthrough.

```text
irislab-compose-project/
├── tests/                                # Tests generated in Section 01
│   ├── load/history-repro.yml            # Task 1: API performance
│   └── e2e/history-pagination.spec.mjs    # Task 2: dashboard navigation
├── CONTRIBUTING.md                       # Team workflow
├── .github/
│   ├── agents/                           # Proposed roles
│   │   ├── architect.agent.md
│   │   ├── developer.agent.md
│   │   └── reviewer.agent.md
│   └── skills/                           # Proposed skills
│       ├── issue-assessment/SKILL.md
│       ├── performance-analysis/SKILL.md
│       └── trace-data/SKILL.md
├── clients/cli/skills/irislab-cli/SKILL.md  # Existing CLI skill
├── specs/001-history-pagination/          # Example feature directory
│   ├── spec.md                           # Expected behavior
│   ├── plan.md                           # Technical decisions
│   └── tasks.md                          # Work in order
└── services/
	├── frontend/
	│   ├── AGENTS.md                     # Proposed frontend instructions
	│   ├── DESIGN.md                     # Proposed dashboard design guidelines
	│   ├── app.py                        # Dashboard and history list
	│   └── api/client.py                 # HTTP client
	└── api/
		└── src/irislab_api/
			├── api/routes/analysis.py    # FastAPI endpoints
			├── schemas/analysis.py       # Response fields
			└── services/analysis.py      # MongoDB and GridFS reads
```

## Building Blocks

Here’s how to prepare each building block for your project.

To get started, open `irislab-compose-project` in VS Code and select **Copilot** in Chat.

### Spec Kit Tasks

Spec Kit breaks a feature into small tasks. Each task describes one step in the implementation. The list shows where to start and helps you track progress.

Open your feature directory under `specs/` and locate `spec.md`, `plan.md`, and `tasks.md`. Identify the first unfinished step and its dependencies. Use your generated IDs rather than copying these examples:

=== "Task 1"

	```markdown
	- [ ] T001 Test the current v1 response and add image-free history.
	- [ ] T002 Return one original picture to its owner.
	- [ ] T003 Add cursor pagination, filters, and sorting to the history query.
	```

=== "Task 2"

	```markdown
	- [ ] T001 Reproduce the missing navigation with the Playwright test.
	- [ ] T002 Add Next and Previous to Recent analyses.
	- [ ] T003 Test page boundaries and unchanged dashboard totals.
	```

### Contribution Guide

The [IrisLab contribution guide](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/CONTRIBUTING.md#workflow-github-flow) applies to every feature. Work on a short-lived branch and keep the pull request focused on your issue, its tests, and documentation.

Read **Workflow: GitHub Flow** in `CONTRIBUTING.md`. In the VS Code branch picker, select the feature branch from the previous section. If Spec Kit did not create one, choose **Create new branch from...**, select `main`, and enter a name such as `feat/history-pagination`.

### Custom Agents

A **custom agent** is a version of Copilot configured for a specific role. The YAML header in each `.agent.md` file limits available tools. The Architect investigates issues and plans changes. The Developer writes tests and implements approved changes. The Reviewer only reads and searches.

Compare the tools and responsibilities in each tab. Follow [Configure Custom Agents](#configure-custom-agents) to set up these roles in VS Code.

=== "Architect"

	Save as `architect.agent.md`.

	```markdown
	---
	name: Architect
	description: Analyze IrisLab issues and plan changes.
	tools: [read, search, MCP_DOCKER/issue_read, MCP_DOCKER/aggregate, MCP_DOCKER/get_datasource, MCP_DOCKER/query_loki_logs, MCP_DOCKER/get_panel_image, MCP_DOCKER/generate_deeplink, request_agent_handoff]
	---
	Trace the GitHub issue through the code. Cite evidence and flag assumptions.
	For performance issues, compare account-scoped GridFS metadata with Grafana metrics and Loki logs.
	Use read-only tools and Grafana Explore links with shorten=false.
	Check the specification and plan. Report open questions in chat.
	Only after task approval, call request_agent_handoff:
	- Label: Start implementation
	  Agent: Developer
	  Prompt: Implement only the approved task and summarize the change.
	```

=== "Developer"

	Save as `developer.agent.md`.

	```markdown
	---
	name: Developer
	description: Implement one approved IrisLab task.
	tools: [read, search, edit, execute]
	---
	Read the specification, plan, and project instructions.
	Implement only the approved task. Ask before changing the plan.
	Report changed files and mark the completed task in tasks.md.
	Do not publish changes.
	```

=== "Reviewer"

	Save as `reviewer.agent.md`.

	```markdown
	---
	name: Reviewer
	description: Compare an IrisLab change with its acceptance criteria.
	tools: [read, search]
	---
	Review the supplied diff without editing files.
	For each issue, cite the file and line, explain the impact,
	and suggest a fix. State what you could not verify.
	```

### Agent Skills

An **agent skill** describes **how to complete a task**. While a custom agent defines a role, a skill gives that agent a set of steps it can reuse. You write the steps once in `SKILL.md` instead of repeating them in every prompt.

A skill changes the steps an agent follows, not its permissions. For example, `performance-analysis` uses the Architect’s read-only Grafana tools.

Under `.github/skills/`, create one folder per tab and save each example as `SKILL.md`. The `name` must match the folder name.

=== "issue-assessment"

	Compares the request with current behavior and the approved plan, then drafts a GitHub comment.

	```markdown
	---
	name: issue-assessment
	description: Use when assessing an IrisLab customer issue before implementation.
	---
	1. Summarize the request in one sentence.
	2. Describe the current behavior. Cite files and lines.
	3. Compare the proposed change with the plan and list affected components.
	4. List acceptance criteria and open questions.
	5. Return a draft GitHub comment in chat. Do not post it.
	```

=== "performance-analysis"

	Compares history response sizes and API handling times for one test run.

	```markdown
	---
	name: performance-analysis
	description: Use when investigating slow IrisLab history reads or large responses.
	---
	1. Confirm the InfluxDB data source UID and test interval. Query Loki for backend logs.
	2. Render available Grafana panels for the same interval. If unavailable,
	   ask for screenshots or exported measurements.
	3. Create two Grafana Explore links using the supplied InfluxDB query for
	   GET /api/v1/analyses. Change only the field: response_bytes or duration_ms.
	4. Compare the first and last reads. Cite the interval and report missing
	   evidence. A generated link alone does not verify a measurement.
	```

=== "trace-data"

	Follows the history request from Streamlit through FastAPI to MongoDB and GridFS.

	```markdown
	---
	name: trace-data
	description: Trace a dashboard value from Streamlit to FastAPI.
	---
	1. Find the function that displays the value.
	2. Follow the client call to the API route and service.
	3. Identify database reads, image encoding and display limits. Do not edit files.
	```

### Instructions

An **instruction** is a rule that tells a coding agent how to work in your project. You can save rules that apply across frontend features in `services/frontend/AGENTS.md` instead of repeating them in every prompt.

For Task 1, give the Developer the contribution guide and existing API tests. Ask it to reuse the ownership checks. Keep feature-specific rules such as `include_image=false` in the specification.

### Frontend Instructions

For Task 2, decide how **Previous** and **Next** should look. If you’re working on Task 1, skip to [Configure Custom Agents](#configure-custom-agents).

Keep **working rules** separate from **visual guidelines**. Look at `render_dashboard()` in `services/frontend/app.py` and note how it displays captions, buttons, and analysis cards. Use those patterns to prepare two files in `services/frontend/`:

=== "AGENTS.md"

	```markdown
	Reuse existing Streamlit controls and layouts.
	Follow the dashboard patterns in DESIGN.md.
	Keep HTTP requests in api/client.py.
	```

=== "DESIGN.md"

	```markdown
	Keep the dashboard's colors, text styles, and spacing.
	Use captions for short summaries above the list.
	Keep each analysis in a bordered card.
	Give navigation buttons clear text labels and visible keyboard focus.
	```

!!! tip "Compare the results"
	In two fresh chats, start from the same code and ask for a layout proposal for **Previous**, **Next**, and the page number. Give both chats the same prompt, but include the two frontend files only in the second. Which proposal reuses more of the dashboard, and which would need fewer manual changes?

## Development Workflow

### Configure Custom Agents

Start with the **Architect**. Saving the agent in the repository makes it available to teammates who open the same project.

1. Open `irislab-compose-project` as the workspace folder in VS Code. In **Explorer**, create `.github/agents/` at the project root if it does not exist.
2. Create `architect.agent.md` in that folder. Copy the contents of the [Architect example](#custom-agents), including both `---` lines but not the surrounding code fences. Save the file.
3. In **Chat → Configure Tools**, match the GitHub, MongoDB, and Grafana tools to the `tools` list. The example uses the [Docker MCP Gateway](./bonus.md#configure-the-mcp-servers). If you connected the servers separately, select the equivalent read-only tools in the agent editor and save your changes.
4. Repeat step 2 for the **Developer** and **Reviewer** using their respective tabs and filenames. Keep command approvals enabled for the Developer.
5. Open the Command Palette and run `Chat: Open Customizations`. Check that all three roles appear under **Agents**. In a new chat, select **Architect** from the agent picker and ask: “Which function handles `GET /api/v1/analyses`? Cite the file and line.” Open the cited route to verify the answer.

!!! info "Optional agent handoff"
	For an optional [handoff](https://code.visualstudio.com/docs/agent-customization/custom-agents#_handoffs), enable `chat.agentHost.handoffs.enabled` in User Settings and start a new chat. If the setting is unavailable, omit `request_agent_handoff` and the handoff instructions from the Architect example. Switch to the Developer manually instead.

### Check the Evidence

Select **Architect** in a new chat and share the evidence from Section 01.

=== "Task 1"

	Supply the InfluxDB data source UID, test interval, and [InfluxDB query](./section-01.md#history-response-size). Include the dashboard URL if you saved one.

	```text
	/performance-analysis How did response size and API handling time change
	during the history test? Show both charts in Grafana Explore.
	```

	Open both links and check that the charts cover the same history reads.

=== "Task 2"

	Share the Playwright report and your [manual pagination check](./section-01.md#check-dashboard-pagination).

	```text
	Compare the first failing Playwright step with the manual check.
	Did the test reach Recent analyses with 12 saved results? Distinguish
	a missing navigation control from a sign-in or test data problem.
	```

### Assess the Request

In the same chat, give the Architect the issue URL and any agreed clarifications. Attach `spec.md`, `plan.md`, and `tasks.md` from the feature directory. Ask the Architect to flag differences between the issue and the existing plan, not to generate a second plan.

=== "Task 1"

	```text
	/issue-assessment I want my ten latest green-eye results without pictures.
	I may want to open one picture later or see the next ten results.
	```

=== "Task 2"

	```text
	/issue-assessment I want to browse five results at a time, newest first.
	With 12 analyses, I expect three pages of five, five, and two results.
	Previous should take me back to the same results I just viewed.
	```

### Trace the History Data

In the same chat, ask the Architect to explain the evidence behind the draft comment.

=== "Task 1"

	```text
	/trace-data Where does the API read and encode the pictures? Does the
	five-card limit change the response? Cite each step and do not edit files.
	```

	Follow `get_analysis_history()` to `analysis_history()` and `get_user_analyses()`. Check where `_history_item()` reads each picture from GridFS and encodes it as Base64.

=== "Task 2"

	```text
	/trace-data Where does the dashboard select the five newest cards?
	Which results does it use for the totals? Cite both calls without edits.
	```

	In `render_dashboard()`, compare `reversed(history[-5:])` with the full history passed to `render_metrics()`. Only the cards should change as users move between pages.

### Delegate Approved Work

Check the draft against `spec.md` and resolve open questions. Keep the comment in chat unless you decide to publish it yourself. Approve the first task separately, review the handoff prompt, and select **Start implementation**. The Developer inherits the chat history.

If you switch manually, give the **Developer** the same request, feature files, and approved task ID. With either approach, attach `CONTRIBUTING.md` and the relevant API or browser tests.

### Implement Tasks Sequentially

Give the Developer one task at a time. Ask for a test with each change.

=== "Task 1"

	1. **List results without pictures (T001).** Check that the default v1 response still includes images in the original order. With `include_image=false`, verify that `id`, `created_at`, and `result` remain, `image_base64` is absent, and GridFS is never opened. Use a test double that fails on a file read.
	2. **Fetch one original (T002).** For `GET /api/v1/analyses/{id}/image`, compare the bytes and content type with the uploaded PNG or JPEG. Verify that another user cannot retrieve it.
	3. **Browse results (T003).** Query `analyses` by `user_id`. Test `eye_color`, `eyes_detected`, `from`, `to`, and `sort` with `limit` and `cursor`. With 12 matching records and a limit of 10, expect 10 then 2, with no gaps or duplicates even when timestamps match.

=== "Task 2"

	1. **Reproduce the issue (T001).** Run the [pagination test](./section-01.md#reproduce-the-issue) with 12 distinct analyses. Confirm that it fails because users cannot reach older results.
	2. **Add navigation (T002).** In `render_dashboard()`, keep the page number in Streamlit session state. Use **Next** and **Previous** to select five cards at a time, newest first. Pass the full history to `render_metrics()`.
	3. **Check the boundaries (T003).** Test empty, single-page, and multipage histories. Check that users cannot go past either end and that the totals stay the same.

### Mark Completed Tasks

After each step, check the test results and mark only that step complete in `tasks.md`. Pause if the Developer proposes changing Streamlit for Task 1 or the API for Task 2. Check the proposal against `plan.md`.

### Review Changes Independently

Start a **new chat** with the **Reviewer** so it does not inherit the Developer's reasoning. Attach the diff, `spec.md`, and `plan.md`. Ask for findings in chat, not edits.

=== "Task 1"

	```text
	Does the image-free path skip GridFS entirely? Can users see only their own
	records and pictures? Check page boundaries and the default dashboard response.
	Cite the file and line for any mismatch.
	```

=== "Task 2"

	```text
	Can users reach every result exactly once when paging forward? Does
	Previous restore the same cards? Check keyboard access, page boundaries,
	and dashboard totals. Cite the file and line for any mismatch.
	```

### Compare the Responses

=== "Task 1"

	Ask the Developer to compare `GET /api/v1/analyses` with `GET /api/v1/analyses?include_image=false` for the **same account without new uploads**. Compare IDs, results, and JSON body sizes. The second response should have the same results and zero image bytes. Test `limit=10` separately so you can tell which change saved bytes. The unchanged Section 01 test still measures the default response.

=== "Task 2"

	[Run the GUI tests](../chapter-04/section-03.md#run-the-gui-tests) and repeat the [manual pagination check](./section-01.md#check-dashboard-pagination). With 12 results, confirm that the three pages show five, five, and two distinct results. The dashboard totals should still cover all 12 on every page.
