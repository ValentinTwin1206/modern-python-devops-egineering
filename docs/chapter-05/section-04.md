# AI-Assisted Implementation

Implement one approved task at a time. Start with the [reviewed tasks from Section 03](./section-03.md#break-the-plan-into-tasks) and the [reproduction evidence from Section 02](./section-02.md#reproduce-the-issue). Check each diff and its tests against the specification before approving the next task.

## Applied Project

Open `tasks.md` for your [assigned issue](./section-02.md#applied-project). Find the first unfinished task whose dependencies are complete. Use the IDs in your file, which may differ from these examples.

=== "Task 1"

    For slow API responses, preserve the existing client contract before measuring the new option.

    ```markdown
    - [ ] T001 Test v1 compatibility and add owner-scoped image-free history with agreed filters and paging.
    - [ ] T002 Return one original picture and test owner-only access.
    - [ ] T003 Compare response sizes and API handling times with Artillery and Grafana.
    ```

=== "Task 2"

    For dashboard pagination, reproduce the missing controls before changing the view.

    ```markdown
    - [ ] T001 Reproduce missing inline navigation with the baseline Playwright test.
    - [ ] T002 Add Next and Previous only to Recent analyses.
    - [ ] T003 Test boundaries, row order, unchanged totals, and full History.
    ```

### Project Layout

These files connect the approved plan to the code and tests. The feature directory and reproduction test names are examples from your workspace, not files supplied by IrisLab.

```text
irislab-compose-project/
├── CONTRIBUTING.md
├── .github/agents/
│   ├── architect.agent.md                  # Investigation and task review
│   └── developer.agent.md                  # Approved implementation tasks
├── clients/cli/skills/irislab-cli/SKILL.md  # Existing CLI skill
├── specs/001-history-pagination/            # Example Spec Kit output
│   ├── spec.md
│   ├── plan.md
│   └── tasks.md
├── tests/
│   ├── load/history-repro.yml               # Example Task 1 scenario
│   └── e2e/history-pagination.spec.mjs       # Example Task 2 test
└── services/
    ├── frontend/
    │   ├── app.py                           # Selects the view
    │   ├── dashboard.py                     # Renders the rows and totals
    │   └── api/client.py                    # HTTP client
    └── api/
        ├── tests/test_api.py
        └── src/irislab_api/
            ├── api/routes/analysis.py       # FastAPI endpoints
            ├── schemas/analysis.py          # Response fields
            └── services/analysis.py         # MongoDB and GridFS reads
```

## Building Blocks

### Contribution Guide

Read **Workflow: GitHub Flow** in `CONTRIBUTING.md`. In the VS Code branch picker, select the short-lived feature branch from Section 03. If Spec Kit didn’t create one, choose **Create new branch from...**, select `main`, and enter a name such as `feat/history-pagination`.

Check the branch and existing changes in **Source Control**. Keep the pull request focused on the issue, its tests, and documentation. Keep `spec.md`, `plan.md`, and `tasks.md` together so the Developer can compare each task with its acceptance criteria and technical decisions.

### Custom Agent: Developer

The **Developer** turns one approved task into a scoped code change and matching tests. Unlike the [Architect](./section-02.md#custom-agent-architect), which investigates and checks the plan, it can edit files and execute project commands. It follows the specification and technical decisions, reports the diff and test results, and stops for your review before the next task.

The existing project agent file defines this role. Its YAML header names the agent, describes its purpose, and selects its tools. The instructions below the header limit the work to an approved task; they don't authorize publication or changes to the plan.

```markdown title=".github/agents/developer.agent.md"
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

### Agent Skills

IrisLab includes a CLI skill in `clients/cli/skills/irislab-cli/`. Use it as a format example, not as an implementation guide for the API or dashboard. For a [reusable procedure](./section-01.md#building-blocks), optionally save one of the following examples as `.github/skills/<name>/SKILL.md`, matching the folder to the `name` field. Ask the Architect to use it and check the evidence it returns. A skill doesn’t grant extra tools.

For the initial GitHub issue investigation, reuse [issue-assessment from Section 02](./section-02.md#skill-issue-assessment). The examples below support data tracing and performance comparisons during implementation and testing.

=== "performance-analysis"

    Compare history response sizes and API handling times across labeled runs using the [history query](./section-02.md#history-response-size).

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

    Follow a dashboard value from Streamlit through FastAPI to MongoDB and GridFS.

    ```markdown
    ---
    name: trace-data
    description: Trace a dashboard value from Streamlit to FastAPI.
    ---
    1. Find the function that displays the value.
    2. Follow the client call to the API route and service.
    3. Identify database reads, image encoding and display limits. Do not edit files.
    ```

### Frontend Instructions

For Task 1, keep API decisions such as `include_image=false` in the specification. Check the existing history, authentication, and owner-scoped get and delete tests in `services/api/tests/test_api.py`, then skip to [Implement Tasks Sequentially](#implement-tasks-sequentially).

For Task 2, inspect `render_dashboard()` and `render_analysis_row()` in `services/frontend/dashboard.py`. Before adding instructions, ask for a layout proposal for **Previous**, **Next**, and the page number in a fresh chat. Request no edits. Then prepare both files below in `services/frontend/`.

Put working rules in the first file so the Developer knows where changes belong.

```markdown title="services/frontend/AGENTS.md"
Reuse existing Streamlit controls and layouts.
Follow the dashboard patterns in DESIGN.md.
Keep HTTP requests in api/client.py.
```

Put the agreed visual guidelines in the second file.

```markdown title="services/frontend/DESIGN.md"
Keep the dashboard's colors, text styles, and spacing.
Use captions for short summaries above the list.
Keep each recent analysis in a bordered card.
Give navigation buttons clear text labels and visible keyboard focus.
```

Repeat the same prompt in another fresh chat with the same application code. Attach both files explicitly. Which proposal reuses more of the dashboard and needs fewer manual changes?

## Development Workflow

### Configure the Developer

1. **VS Code workspace:** Open `irislab-compose-project` in its Dev Container. In Explorer, open the existing `.github/agents/developer.agent.md`. Compare its header and instructions with the [Developer definition](#custom-agent-developer), preserving any applicable project rules. Don't create a duplicate agent.
2. **Command Palette:** Run `Chat: Open Customizations`. Confirm that **Developer** appears under **Agents**, then select it in a new chat. If it isn't listed, check the file location and YAML header and save the file again.
3. **Chat → Configure Tools:** Verify that reads, searches, edits, and command execution are available. Keep command approvals enabled and omit unrelated MCP tools. Check that commands will run in the Dev Container rather than on the host.
4. **Task review:** Give the Architect the specification, plan, and task list. Ask it to check the first eligible task against the evidence. Resolve discrepancies yourself before approving a task ID.
5. **Configuration check:** Attach the feature’s `tasks.md` to the Developer and ask it to summarize the eligible task, applicable instructions, and intended test commands without editing files or running anything. Compare its answer with the task and plan before starting implementation.

!!! info "Optional agent handoff"
        If your VS Code version supports [handoffs](https://code.visualstudio.com/docs/agent-customization/custom-agents#_handoffs) through `chat.agentHost.handoffs.enabled`, enable it in User Settings. Add `request_agent_handoff` to the Architect’s `tools` list and append the following instructions below its Markdown body:

        ```text
        Only after explicit approval of a task ID, call request_agent_handoff:
        - Label: Start implementation
            Agent: Developer
            Prompt: Implement only the approved task. Include its ID and tasks.md path in your summary.
        ```

        Start a fresh chat to pick up the change. Check the task ID and path before accepting the handoff. If the setting or tool is unavailable, leave the Architect unchanged and select **Developer** manually. Use only one path to start the task.

### Implement Tasks Sequentially

Use the [configured Developer](#configure-the-developer) through the handoff or a new chat. Attach your feature’s `tasks.md` or supply its path. Replace `<task-id>` with the single ID you approve and confirm the scope before allowing edits or commands.

```text
Implement only <task-id> from the attached tasks.md. Follow the adjacent
spec.md and plan.md. Report the diff, tests run, results, and anything
you couldn’t verify. Stop for my review.
```

Compare the diff and test output with the approved task before continuing. If you reproduced the issue manually, prepare the corresponding regression test before changing application behavior.

=== "Task 1"

    1. **List results without pictures (T001).** Verify that the default v1 response still includes images and preserves field values and order. For `include_image=false`, check that `id`, `created_at`, and `result` remain and `image_base64` is absent, not null. Use a test double that fails if the service opens a GridFS download stream. Removing the field after `_history_item()` reads and encodes the image wouldn’t avoid the read.

        Test both modes with two accounts. Verify that each sees only its own analyses. Check the [approved filters and paging controls](./section-03.md#plan-the-change) before image reads. Include equal timestamps to catch skipped or repeated results at a page boundary.

    2. **Fetch one original (T002).** For the proposed `GET /api/v1/analyses/{id}/image`, compare the bytes and content type with the uploaded PNG or JPEG. Test that another user can’t retrieve it and that unauthenticated requests fail. Existing ownership tests don’t cover the new endpoint.
    3. **Measure performance (T003).** Leave this task open until you [compare the responses in Section 05](./section-05.md#verify-the-change). Passing API tests don’t establish a reduction in handling time.

=== "Task 2"

    1. **Reproduce the issue (T001).** Run the [baseline Playwright test](./section-02.md#reproduce-the-issue) with 12 distinct analyses. Confirm that sign-in succeeds, History shows all 12, and the five newest rows appear on the dashboard. Save the failure at the missing inline navigation, not a setup failure.
    2. **Add navigation (T002).** In `dashboard.py`, keep the page number in Streamlit session state. In `render_dashboard()`, page only **Recent analyses** using `RECENT_LIMIT`. Keep **History** unsliced. Compute `dashboard_stats(history)` from the full list and keep `render_cards()` showing the full-list statistics.
    3. **Check the boundaries (T003).** Rerun the same test. Check empty, single-page, and multipage histories. With 12 results, verify five, five, and two rows, newest first, without gaps or duplicates. **Previous** must restore the same rows. Check both navigation limits, unchanged totals, and the complete **History** view.

### Mark Completed Tasks

Inspect the changed files and actual test output, not just the Developer’s summary. For a reproduction task, the expected failure is the evidence. For a fix, check the passing run against that failure. If the Developer proposes changing Streamlit for Task 1 or the API for Task 2, pause and compare the proposal with `plan.md`.

Mark only the verified task `[x]` in `tasks.md`. Leave blocked or unmeasured work unchecked. Approve the next eligible ID explicitly.

### Prepare for Testing

Keep the reviewed diff, task IDs, test commands, and results together. For Task 1, retain the original scenario, data conditions, and measurement interval for the open T003 comparison. For Task 2, keep both the original failure and the passing run with the same 12 analyses.

Use this evidence to [verify the change in Section 05](./section-05.md#verify-the-change).

