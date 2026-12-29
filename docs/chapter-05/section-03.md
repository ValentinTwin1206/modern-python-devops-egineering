# AI-Assisted Implementation

Start with the `tasks.md` file you generated and reviewed in [Section 02](./section-02.md#break-the-plan-into-tasks). The **Developer** implements one approved task at a time. You check the tests and review each change against the specification before moving on.

## Applied Project

Open `tasks.md` for your [assigned issue](./section-01.md#applied-project). Find the first unfinished task whose dependencies are complete. The tabs show the example tasks from Section 02.

=== "Task 1"

	**Slow API responses**

	```markdown
	- [ ] T001 Test the current v1 response and add image-free history.
	- [ ] T002 Return one original picture to its owner.
	- [ ] T003 Verify reduced response sizes and API handling times with Artillery and Grafana.
	```

=== "Task 2"

	**Dashboard pagination**

	```markdown
	- [ ] T001 Reproduce the missing navigation with the Playwright test.
	- [ ] T002 Add Next and Previous to Recent analyses.
	- [ ] T003 Test page boundaries and unchanged dashboard totals.
	```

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
├── tests/                                # Example paths for the Section 01 tests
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

### Spec Kit Tasks

Spec Kit breaks a feature into small tasks. Each task describes one step in the implementation. The list shows where to start and helps you track progress.

Use the task IDs in your file, which may differ from the [examples above](#applied-project). Keep `spec.md` and `plan.md` alongside `tasks.md` so the Developer can check the expected behavior and technical decisions.

### Contribution Guide

The `CONTRIBUTING.md` applies to every feature. Work on a short-lived branch and keep the pull request focused on your issue, its tests, and documentation.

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
	Read and follow CONTRIBUTING.md at the repository root and any applicable project instructions.
	Read the approved task in tasks.md and the spec.md and plan.md in the same directory.
	Find the relevant tests in the repository and run them after making changes.
	Implement only the approved task. Ask before changing the plan.
	Report changed files and test results, then stop for review.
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

These skills are optional for implementation. To add a skill, create a folder under `.github/skills/` and save the example as `SKILL.md`. The `name` must match the folder name.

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

	Compares history response sizes and API handling times across test runs.

	```markdown
	---
	name: performance-analysis
	description: Use when investigating slow IrisLab history reads or large responses.
	---
	1. Confirm the InfluxDB data source UID and labeled test intervals. Check Loki for errors.
	2. Render available Grafana panels for each interval. If unavailable,
	   ask for screenshots or exported measurements.
	3. For each interval, create two Grafana Explore links using the supplied query for
	   GET /api/v1/analyses. Change only the field: response_bytes or duration_ms.
	4. Compare successful reads across intervals. Report size and handling time
	   separately. Flag missing measurements. A link alone is not evidence.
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

For Task 1, the Developer can find the existing ownership checks in the API tests. Keep feature-specific rules such as `include_image=false` in the specification.

### Frontend Instructions

For Task 2, document the agreed design for **Previous** and **Next**. If you’re working on Task 1, skip to [Implement Tasks Sequentially](#implement-tasks-sequentially).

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

### Configure Custom Agents

If you already [configured the agents in Section 01](./section-01.md#configure-the-building-blocks), skip to [Implement Tasks Sequentially](#implement-tasks-sequentially). Otherwise, set up the roles once for your project.

1. Open `irislab-compose-project` as the workspace folder in VS Code. In **Explorer**, create `.github/agents/` at the project root if it does not exist.
2. Create `architect.agent.md` in that folder. Copy the contents of the [Architect example](#custom-agents), including both `---` lines but not the surrounding code fences. Save the file.
3. In **Chat → Configure Tools**, match the GitHub, MongoDB, and Grafana tools to the `tools` list. The example uses the [Docker MCP Gateway](../chapter-bonus/bonus-04.md#configure-the-mcp-servers). If you connected the servers separately, select the equivalent read-only tools in the agent editor and save your changes.
4. Repeat step 2 for the **Developer** and **Reviewer** using their respective tabs and filenames. Keep command approvals enabled for the Developer.
5. Open the Command Palette and run `Chat: Open Customizations`. Check that all three roles appear under **Agents**. In a new chat, select **Architect** from the agent picker and ask: “Which function handles `GET /api/v1/analyses`? Cite the file and line.” Open the cited route to verify the answer.

!!! info "Optional agent handoff"
	For an optional [handoff](https://code.visualstudio.com/docs/agent-customization/custom-agents#_handoffs), enable `chat.agentHost.handoffs.enabled` in User Settings and start a new chat. If the setting is unavailable, omit `request_agent_handoff` and the handoff instructions from the Architect example. Switch to the Developer manually instead.

## Development Workflow

### Implement Tasks Sequentially

Start a new chat with the **Developer**. Attach your feature’s `tasks.md` or give its path so the Developer knows which feature you mean. The [Developer’s instructions](#custom-agents) tell it where to find the other files and tests. Replace `<task-id>` with the ID you approve.

```text
Implement only <task-id> from tasks.md.
```

Use the examples below to check each task before approving the next one.

=== "Task 1"

	1. **List results without pictures (T001).** Check that the default v1 response still includes images in the original order. With `include_image=false`, verify that `id`, `created_at`, and `result` remain, `image_base64` is absent, and GridFS is never opened. Use a test double that fails on a file read.
	2. **Fetch one original (T002).** For `GET /api/v1/analyses/{id}/image`, compare the bytes and content type with the uploaded PNG or JPEG. Verify that another user cannot retrieve it.
	3. **Measure performance (T003).** Leave this task open until you [compare the responses in Section 04](./section-04.md#verify-the-change).

=== "Task 2"

	1. **Reproduce the issue (T001).** Run the [Playwright pagination test](./section-01.md#reproduce-the-issue) with 12 distinct analyses. Confirm that sign-in succeeds and the five newest cards appear, but older results are out of reach. Save the failure report for [Section 04](./section-04.md#verify-the-change).
	2. **Add navigation (T002).** In `render_dashboard()`, keep the page number in Streamlit session state. Use **Next** and **Previous** to select five cards at a time, newest first. Pass the full history to `render_metrics()`.
	3. **Check the boundaries (T003).** Rerun the same test after adding navigation. Check that **Previous** restores the same cards and that totals stay unchanged. Test empty, single-page, and multipage histories. Users should never be able to navigate past either end.

### Mark Completed Tasks

After each step, check the test results and mark only that step complete in `tasks.md`. Pause if the Developer proposes changing Streamlit for Task 1 or the API for Task 2. Check the proposal against `plan.md`.

### Prepare for Testing

Keep the Developer’s test results with your task list. For dashboard pagination, save both the original failure report and the passing run. In [Section 04](./section-04.md), you’ll use these results to identify missing checks and verify the change.
