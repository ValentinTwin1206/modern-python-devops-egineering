# AI-Assisted Testing

**Testing** checks whether a change behaves as expected. **Monitoring** tracks measurements such as response size and handling time. Together with logs, these measurements help you explain what happened during a test.

## Applied Project

Follow the tab for your [assigned issue](./section-01.md#applied-project).

=== "Task 1"

	Bob has implemented [image-free history](./section-06.md#compare-the-responses). Alice asks two questions: Does the customer still get the same results? How much less data does the API send?

=== "Task 2"

	The dashboard shows only the five newest analyses. Write a new Playwright test **before** adding pagination. Run it again after implementation to check navigation and dashboard totals.

## Building Blocks

### Repeatable Regression Tests

A **regression test** checks that a change hasn’t broken existing behavior. Use **pytest** to compare API responses and **Playwright** to check what users see. You can also write a test for a missing feature. Once the feature works, keep the test to catch regressions.

### Playwright Test Agents

[Playwright Test Agents](https://playwright.dev/docs/test-agents) help you turn a user action into a browser test. Once you save the test, CI can run it without an AI agent.

| Agent | What it does | What you check |
|---|---|---|
| Planner | Explores the running app and writes a Markdown test plan. | Does the plan distinguish current behavior from expected behavior? |
| Generator | Turns the plan into code and tries the steps in the browser. | Does the test identify the expected results, not just count cards? |
| Healer | Replays a failed test and suggests a repair. | Is the test outdated, or is the feature missing or broken? |

## Development Workflow

### Install Playwright Agents

In VS Code 1.105 or later, follow the [Chapter 4 setup](../chapter-04/section-03.md#prepare-the-setup) and open the [IrisLab Dev Container](../chapter-04/section-03.md#create-the-environment). The container installs Playwright with the project’s test dependencies.

From the repository root in the container, check that Playwright is version 1.56 or later:

```bash
npx playwright --version
```

Generate the agent definitions for VS Code:

```bash
npx playwright init-agents --loop=vscode --config=tests/playwright.config.mjs
```

### Configure in VS Code

The installation command creates the agent definitions and registers the `playwright-test` server in `.vscode/mcp.json`. If the agents already use the IrisLab configuration, skip to [Automate the Checks](#automate-the-checks).

1. Open `.vscode/mcp.json` and find `playwright-test` under `servers`. IrisLab keeps its browser settings in `tests/`, so append `"--config=tests/playwright.config.mjs"` to the server’s `args` list if it’s missing. Leave the other servers unchanged.
2. Open the Command Palette and run **MCP: List Servers**. Select **playwright-test** and choose **Start** or **Restart**. Review the command before trusting the server.
3. Open the agent picker in VS Code Chat. Look for **Planner**, **Generator**, and **Healer**. If they’re missing, run **Developer: Reload Window** and check again.

### Automate the Checks

=== "Task 1"

	Ask the **Developer** to check the existing API tests before adding new ones:

	```text
	Use pytest to compare the default history response with include_image=false.
	Check that IDs, order and results match. Only the default should include
	image_base64. Fail the test if the image-free request reads from GridFS.
	Add only missing checks. Run the relevant tests and report the results.
	```

=== "Task 2"

	Use a separate training account with exactly 12 distinct analyses. Record their expected order, newest first. Leave the history unchanged for both runs. If you already created the [Section 01 test](./section-01.md#reproduce-the-issue), keep it and add a separate test for dashboard totals.

### Plan the Browser Test

A **seed test** gives the Planner a starting point. Reuse the sign-in setup from `tests/e2e/app.spec.mjs` to open the dashboard with an isolated training account. Keep credentials out of chat.

In VS Code Chat, select **Planner** and attach the seed test and `tests/playwright.config.mjs`:

=== "Task 1"

	```text
	Plan one dashboard test. Upload tests/samples/blue-eyes.png and identify
	the new result in Recent analyses. Reload and find the same result again.
	Explain how to distinguish it from earlier uploads of the same sample.
	Save the steps and expected results in specs/dashboard-history.md.
	```

=== "Task 2"

	Attach the [manual pagination check](./section-01.md#check-dashboard-pagination) and your ordered list of results. The Planner can inspect the current cards but cannot explore controls that don’t exist yet.

	```text
	Plan a test for Recent analyses with 12 distinct results. Identify how
	to recognize each card and read the dashboard totals. Describe Next and
	Previous as expected behavior, not controls you have already verified.
	Cover both page boundaries and the return trip to the first page.
	Save the plan in specs/dashboard-pagination.md.
	```

### Generate and Run the Browser Test

Give **Generator** the approved plan and seed test. Prefer [locators](https://playwright.dev/docs/locators) that find controls by role or label rather than by position.

=== "Task 1"

	Ask Generator to extend the existing dashboard test in `tests/e2e/`. Check that it finds the specific upload after reload. A check for any result could pass even if the upload failed.

=== "Task 2"

	```text
	Write a new Playwright test in tests/e2e/history-pagination.spec.mjs.
	Reuse sign-in from app.spec.mjs. Do not edit the application.
	Check the 12 expected results in order across pages of five, five, and two.
	Use Next twice, then Previous twice. Verify the same cards on the way back
	and prevent navigation past either end. Check totals against the full
	history on every page. If the navigation test already exists, keep it
	and write only the new totals test. Do not skip missing controls.
	```

	If Generator stops at a missing button, ask the **Developer** to finish the test from the approved plan without changing the dashboard.

[Run the GUI tests](../chapter-04/section-03.md#run-the-gui-tests) and confirm that the new test ran. If you suspect a test problem, give **Healer** the test name and failure report. Review any proposed repair before rerunning the test.

!!! warning "Keep the expected result"
	A renamed heading may need a new locator. A missing upload or an unimplemented **Next** button is not a locator problem. Don’t accept a skipped test or a weaker check to get a passing run.

### Verify the Change

=== "Task 1"

	The dashboard test checks what users see. To measure what the API sends, [compare the two requests directly](./section-06.md#compare-the-responses). The metrics identify the path but omit the query string, so use separate time windows.

	1. After all uploads finish, send five `GET /api/v1/analyses` requests. Record the start time, end time, and time zone.
	2. Repeat with `GET /api/v1/analyses?include_image=false` using the same account and client. Keep the history unchanged.
	3. Give the **Architect** both labeled intervals, the InfluxDB data source UID, and the [Section 01 query](./section-01.md#history-response-size). Ask it to compare the runs:

	```text
	/performance-analysis Create Grafana Explore links for response_bytes and
	duration_ms in each interval. Check Loki for failed history requests.
	Flag missing or extra reads. If you can’t see the values, ask for an export.
	```

	Open the links and match the readings to the successful requests. A missing `Content-Length` can leave `response_bytes` empty; don’t count it as zero. Compare bytes per response and API handling time separately. If only the response size fell, report less traffic, not a faster dashboard.

=== "Task 2"

	1. Before implementation, confirm that sign-in succeeds and the five newest cards appear. Save the failure report showing that users cannot reach the next page.
	2. [Implement dashboard pagination](./section-06.md#implement-tasks-sequentially) without changing the API. Rerun the same test with the same account.
	3. Check that all 12 results appear exactly once on the forward trip, **Previous** restores each page, and the totals never change. Save both reports for review.

Attach the test reports and any relevant charts and time windows to the pull request for [AI-assisted review](./section-10.md).
