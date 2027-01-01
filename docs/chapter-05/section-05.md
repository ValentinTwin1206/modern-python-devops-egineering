# AI-Assisted Testing

Compare the change with the original failure under the same conditions. Bring the [diff, tests, and results from Section 04](./section-04.md#prepare-for-testing) and reuse the [Chapter 04 test setup](../chapter-04/section-03.md#prepare-the-setup).

## Applied Project

Follow the tab for your [assigned issue](./section-02.md#applied-project). Use the IDs from your [approved tasks](./section-03.md#break-the-plan-into-tasks).

=== "Task 1"

    Verify that image-free history returns the same results and that only the owner can download an original picture. Use Artillery and Grafana to compare response size and API handling time separately. Leave T003 open until you have measurements.

=== "Task 2"

    Compare the [original failing Playwright run](./section-04.md#implement-tasks-sequentially) with the updated dashboard. Before the change, **Recent analyses** showed the five newest rows without inline navigation. **History** already showed all 12.

## Building Blocks

### Repeatable Regression Tests

Keep a test that reproduces the original failure so you can catch it if it returns. Use pytest to check the API contract and Playwright to check what users see. A smaller response doesn’t prove that the API skipped a database read. Test the read directly and use monitoring to measure the effect.

### Playwright Test Agents

Use [Playwright Test Agents](https://playwright.dev/docs/test-agents) to extend the existing browser tests. Once saved, the tests can run in CI without an agent.

| Agent | What it does | What you check |
|---|---|---|
| Planner | Explores the running app and writes a Markdown test plan. | Does the plan distinguish current behavior from expected behavior? |
| Generator | Turns the plan into code and tries the steps in the browser. | Does the test identify the expected results, not just count rows? |
| Healer | Replays a failed test and suggests a repair. | Is the test outdated, or is the feature missing or broken? |

## Development Workflow

### Install Playwright Agents

Use VS Code 1.105 or later and the [IrisLab (CI) Dev Container](../chapter-04/section-03.md#create-the-environment). Check that the running services use the revision you want to test. The container includes Playwright, but Chromium installation depends on `INSTALL_PLAYWRIGHT_BROWSERS=1` at build time.

From the IrisLab root in the container, check that Playwright is version 1.56 or later:

```bash
npx playwright --version
```

Generate the agent definitions for VS Code using IrisLab’s browser configuration:

```bash
npx playwright init-agents --loop=vscode --config=tests/playwright.config.mjs
```

### Configure in VS Code

1. Inspect the generated definitions and find `playwright-test` under `servers` in `.vscode/mcp.json`. If missing from the server’s `args` list, append `"--config=tests/playwright.config.mjs"`. Leave other servers unchanged.
2. Run **MCP: List Servers** from the Command Palette. Select **playwright-test** and choose **Start** or **Restart**. Review the command before trusting the server.
3. Check the VS Code Chat agent picker for **Planner**, **Generator**, and **Healer**. If they’re missing, run **Developer: Reload Window** and check again.

### Automate the Checks

=== "Task 1"

    Ask the [Developer](./section-04.md#configure-the-developer) to inspect `services/api/tests/test_api.py` before adding tests:

    ```text
    Use pytest to compare the default history response with include_image=false
    for the same account and records. Check IDs, timestamps, order, and results.
    Only the default should include image_base64. Fail the image-free test if
    the service opens a GridFS download stream. Check that neither list exposes
    another user's records. Compare the owner's downloaded PNG or JPEG with
    the original bytes and content type. Reject access by a second account
    and unauthenticated requests. Add only missing checks. Run the relevant
    tests and report the commands and results.
    ```

    Compare the assertions with the approved filters and page boundaries. Check the actual pytest output before accepting the report.

=== "Task 2"

    Reuse the baseline test and training account from Section 04. Keep the same 12 distinct analyses. Record their order, newest first, and the summary values for the full list. In `dashboard.py`, check that `dashboard_stats(history)` still receives all rows and `render_cards()` displays those statistics.

### Plan the Browser Test

A **seed test** gives the Planner a starting point. Reuse the sign-in setup from `tests/e2e/app.spec.mjs` with an isolated training account. Keep credentials out of chat. Select **Planner** and attach the seed test and `tests/playwright.config.mjs`.

=== "Task 1"

    Use a separate account for this upload so the measurement data stays unchanged:

    ```text
    Plan one dashboard test. Upload tests/samples/blue-eyes.png and identify
    the new result in Recent analyses. Reload and find the same result again.
    Explain how to distinguish it from earlier uploads of the same sample.
    Save the steps and expected results in specs/dashboard-history.md.
    ```

=== "Task 2"

    Attach the existing test, the [manual pagination check](./section-02.md#check-dashboard-pagination), and your ordered list of results:

    ```text
    Review the existing test for Recent analyses. Identify missing checks for
    row order, Next and Previous, page boundaries, unchanged totals, and the
    full History view. Include empty and single-page histories separately.
    Save the plan in specs/dashboard-pagination.md.
    ```

### Generate and Run the Browser Test

Compare the plan with the specification. Give **Generator** the approved plan and seed test. Prefer [locators](https://playwright.dev/docs/locators) that find controls by role or label rather than position.

=== "Task 1"

    Ask Generator to extend the existing dashboard test in `tests/e2e/`. Check that it finds the specific upload after reload. A check for any result could pass even if the upload failed.

=== "Task 2"

    Ask Generator to extend the baseline test without changing the application:

    ```text
    Add only missing Playwright checks. Verify the 12 expected results in
    Recent analyses in order across pages of five, five, and two. Use Next
    twice, then Previous twice. Verify the same rows on the way back and
    check that navigation stops at either end. Check totals on every page
    and all 12 rows in History. Use separate accounts for empty and single-page
    histories. Report missing controls instead of skipping checks.
    ```

[Run the GUI tests](../chapter-04/section-03.md#run-the-gui-tests) and confirm that the expected checks ran. If you suspect a test problem, give **Healer** the test name and failure report. Review any proposed repair before rerunning the test.

!!! warning "Keep the expected result"
    A renamed heading may need a new locator. A missing upload or an unimplemented **Next** button is not a locator problem. Report the failing step to the Developer rather than accepting a skipped test or a weaker assertion.

### Verify the Change

=== "Task 1"

    **Compare the responses (T003).** The flow in `tests/load/helpers/performance-flow.cjs` includes uploads. Use the [repeated-read check](./section-02.md#check-repeated-refreshes) instead. Compare the original default run with the updated default first. Then isolate the effect of omitting pictures on the updated branch. Ask the Developer to run the comparison:

    ```text
    Use Artillery to send five GET /api/v1/analyses requests, then five
    with ?include_image=false in a separate, nonoverlapping interval.
    Use the same account, client, data, and request spacing. No uploads.
    Check successful responses, matching IDs, order, and results. Only the
    default should include image_base64. Save both reports with the revision,
    response mode, start time, end time, and time zone.
    ```

    The endpoint label omits the query string. In Grafana Explore, run the [Section 02 Flux query](./section-02.md#history-response-size) for each interval, first with `response_bytes`, then with `duration_ms`. Give the Architect the intervals, query, and InfluxDB data source UID. Omit the slash command if you haven’t configured the [performance analysis skill](./section-04.md#agent-skills).

    ```text
    /performance-analysis Compare response_bytes and duration_ms across the runs.
    Link both charts in Grafana Explore for each interval. Check Loki for failures.
    Flag missing or extra reads. If you can't see the values, ask for an export.
    ```

    Match the points to successful requests. Repeat contaminated runs. As `services/api/tests/test_metrics_middleware.py` shows, a missing `Content-Length` can leave `response_bytes` absent, not zero. If only size fell, report fewer bytes, not a faster dashboard. API handling time isn’t the customer’s full wait. Mark T003 complete only when the evidence meets the agreed criteria.

=== "Task 2"

    1. Check that the original report from Section 04 reached the newest five rows and failed at missing inline navigation, not sign-in.
    2. In the passing run, verify that **Next** shows five older rows and then the last two. Each result must appear exactly once going forward. **Previous** must restore the same rows. Check both navigation limits.
    3. Compare totals on every page with the baseline and confirm that **History** still shows all 12 rows together. Save both reports. If they disagree with the app, repeat the [manual check](./section-02.md#check-dashboard-pagination) with the same account.

Attach the reports, relevant charts, and time windows to the pull request for [AI-assisted review](./section-06.md#review-changes-independently).
