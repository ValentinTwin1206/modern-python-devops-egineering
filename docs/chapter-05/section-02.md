# AI-Assisted Analyzation

**AI-assisted analysis** means using AI to understand a reported problem before deciding how to solve it. A coding agent can summarize a GitHub issue, trace the relevant code, and suggest ways to reproduce the behavior. You check its findings against the code and observations, distinguish evidence from assumptions, and identify questions that need clarification.

In this chapter, you’ll work with one GitHub issue throughout the complete AI-SDLC: from investigation through specification, implementation, testing, and review to customer acceptance. 

This section establishes the starting point of the AI SDLC: what the customer needs, what you can reproduce, and what remains unclear.

## Applied Project

Follow the same issue through customer acceptance. If you don’t have an assigned GitHub issue, use the corresponding report below as your source.

=== "Task 1"

    **Bug report: Slow API responses**

    !!! quote "Loading our analysis history is slow and uses more data than expected"
        We use the IrisLab API to show our staff the five most recent analysis results. When we started using IrisLab, the list appeared almost immediately. Now we often wait several seconds for it to load.

        Our network monitor also shows tens of megabytes downloaded each time we refresh the list. We see this even when nobody has submitted a new analysis. We can't explain where all that traffic comes from.

        **How to reproduce**

        1. Sign in with an account that has several weeks of saved analyses.
        2. Request the history with `GET /api/v1/analyses` and note the time and data downloaded.
        3. Repeat the request without adding any analyses. Then try the same steps with a new account.

        **What we expected:** Checking our latest results should be quick and use little data. With a new account it still is. Could you investigate the difference?

=== "Task 2"

    **Feature request: Dashboard pagination**

    !!! quote "Let us browse older analyses on the dashboard"
        Our team often needs to review an analysis from the previous shift. The five results under **Recent analyses** are useful, but once we upload more samples, we can’t reach the older results from that list.

        Could you add **Next** and **Previous** buttons below the list so we can browse five results at a time?

        **How we’d like it to work**

        1. Open the dashboard and see the five newest results.
        2. Select **Next** to see the next five older results.
        3. Select **Previous** to return to the five results we just viewed.

        **Example:** If we have 12 analyses, we’d expect three pages with five, five, and two results. We shouldn’t be able to go past the first or last page.

### Project Layout

Start at the screen or endpoint named in the report. Use these files to check the agent’s explanation.

```text
irislab-compose-project/
├── README.md
├── .github/agents/
│   └── architect.agent.md                # Investigation role created below
├── .github/skills/issue-assessment/
│   └── SKILL.md                          # Architect's issue-reading procedure
├── tests/load/
│   ├── history.yml                       # Artillery scenario
│   └── helpers/performance-flow.cjs       # Sign-in, uploads, and history reads
└── services/
    ├── frontend/
    │   ├── app.py                        # Selects the view
    │   ├── dashboard.py                  # Renders Recent analyses and History
    │   └── api/client.py                 # Requests the history
    └── api/src/irislab_api/
        ├── api/routes/analysis.py        # FastAPI endpoints
        └── services/analysis.py          # MongoDB and GridFS reads
```

## Building Blocks

### Custom Agent: Architect

The **Architect** investigates the assigned GitHub issue before implementation starts. It traces the reported behavior through the code, compares observations with service data, and reports evidence and open questions. You verify its findings before using them for specification and planning.

The following agent file combines a YAML header with instructions. The `name` identifies the role in the agent picker, `description` explains its purpose, and `tools` restricts the available operations. The body tells the Architect how to investigate and where to stop.

```markdown title=".github/agents/architect.agent.md"
---
name: Architect
description: Analyze IrisLab issues and plan changes.
tools: [read, search, MCP_DOCKER/issue_read, MCP_DOCKER/aggregate, MCP_DOCKER/get_datasource, MCP_DOCKER/query_loki_logs, MCP_DOCKER/get_panel_image, MCP_DOCKER/generate_deeplink]
---
Trace the GitHub issue through the code. Cite files and lines.
Use issue-assessment with GitHub MCP to read the supplied issue and its comments.
If GitHub MCP is unavailable, use the supplied report and flag missing comments.
Separate observations from assumptions. Report open questions in chat.
For performance issues, compare account-scoped GridFS metadata with
Grafana metrics and Loki logs. Flag missing evidence.
Use read-only tools and Grafana Explore links with shorten=false.
Check the specification and plan only when supplied.
Never edit files, run tests, or start implementation on your own.
```

The built-in `read` and `search` tools let the Architect follow functions and inspect project files. The MCP tools provide issue details, storage metadata, and monitoring evidence. Editing and terminal execution are deliberately excluded: reproduction tests are reviewed and run separately.

Tool IDs depend on the connected servers. Match the example to your gateway's available tools during [configuration](#configure-and-use-the-architect). Tool availability alone doesn't enforce read-only access: use restricted service accounts and reject writes, including MongoDB `$out` and `$merge` stages.

### MCP Servers and Tools

The Architect uses the [MCP connection from Section 01](./section-01.md#connect-the-clients-to-the-gateway) to check different parts of the report. A database file size, an HTTP response size, and the number of rows on screen answer different questions.

| MCP server | Tools in the example | Purpose in the investigation |
|---|---|---|
| GitHub | `issue_read` | Read the issue and follow-up comments. Distinguish customer examples from measurements. |
| MongoDB | `aggregate` | Filter GridFS file metadata by the account’s internal `metadata.user_id`. Compare file counts and lengths without retrieving images. |
| Grafana | `get_datasource`, `query_loki_logs`, `get_panel_image`, `generate_deeplink` | Check the InfluxDB data source, inspect logs and panels, and link to Explore without saving a dashboard or shortened link. |
| Context7 (optional) | Library resolution and documentation lookup; add the available IDs if needed | Check the project’s FastAPI version and response-model behavior. These tools aren't included in the default agent file. |

### Skill: Issue Assessment

The Architect uses **issue-assessment** with GitHub MCP to start the investigation. The skill turns the issue and comments into a source-backed summary, affected components, preliminary acceptance criteria, and open questions. It returns a draft comment for your review rather than posting it. An approved plan isn't required at this stage.

```markdown title=".github/skills/issue-assessment/SKILL.md"
---
name: issue-assessment
description: Use when assessing an IrisLab customer issue before implementation.
---
1. Read the supplied GitHub issue and comments using the available GitHub MCP tools.
    If unavailable, use the supplied report and flag missing comments.
2. Summarize the request in one sentence.
3. Describe the current behavior. Cite files and lines; separate evidence from assumptions.
4. List affected components and preliminary acceptance criteria.
    Compare with the specification and plan only when supplied.
5. List open questions and return a draft GitHub comment in chat. Do not post it.
```

The skill reuses the Architect's issue-reading and code-inspection tools. It doesn't grant editing or GitHub write access. Later, the same procedure can compare the request with the approved specification and plan.

## Development Workflow

<a id="configure-the-architect"></a>

### Configure and Use the Architect

1. **VS Code workspace:** Open `irislab-compose-project`. Use the window where the [gateway connection](./section-01.md#connect-the-clients-to-the-gateway) is available. IrisLab ships GitHub actions and workflows, not this course role.
2. **Explorer:** Create `.github/agents/` if needed. Save the [Architect example](#custom-agent-architect) as `architect.agent.md`, including the YAML header and instructions but not the surrounding code fences. Preserve existing customizations.
3. **Agent editor and Chat → Configure Tools:** Match the `tools` entries to your [gateway profile](../chapter-bonus/bonus-04.md#configure-the-mcp-servers). Keep the built-in reads and searches and the listed service operations. Remove unavailable IDs; add Context7's documentation tools only if needed. Verify read-only credentials and keep editing and terminal tools excluded.
4. **Command Palette:** Run `Chat: Open Customizations`. Confirm that **Architect** appears under **Agents**, then select it in a new chat. Check that the intended tools are available.
5. **Configuration check:** Ask, “Which function handles `GET /api/v1/analyses`? Cite the file and line.” Open `services/api/src/irislab_api/api/routes/analysis.py` and verify that `analysis_history()` handles the list, not the single-item route. Confirm that the agent hasn't changed files or run commands.

Leave specification checks for [Section 03](./section-03.md#check-for-consistency) and the optional handoff for [Section 04](./section-04.md#configure-the-developer). There are no approved implementation tasks yet.

### Analyse the Issue

Save the [skill example](#skill-issue-assessment) as `.github/skills/issue-assessment/SKILL.md`, keeping the folder name and `name` identical. Preserve an existing skill rather than overwriting it. Run `Chat: Open Customizations` and check that **issue-assessment** appears under **Skills**, then start a new Architect chat.

Read your [assigned issue](#applied-project). Note the current behavior, the expected behavior, and one question for the customer. Give the Architect the repository and issue number or paste the report in place of the first sentence.

```text
Analyze issue #<number> in <owner/repository>. Summarize the problem and
expected behavior. Cite the code, distinguish facts from assumptions,
and describe a repeatable test. What can Grafana show, and what must
we check elsewhere? Don’t run tests, change files, or propose a fix.
```

Inspect the GitHub tool calls and check the cited code and draft comment against the issue. Keep publication a separate human decision. These example reports describe what to test, not what a run proved.

=== "Task 1"

    !!! quote "Slow API responses"
        The customer shows only five results. `get_user_analyses()` follows the signed-in user’s analysis IDs. For each available document, `_history_item()` opens a GridFS stream and Base64-encodes the image. This could explain a large response, but it doesn’t establish how long the customer waits.

        1. Use one Artillery virtual user with an empty history. Read the history twice.
        2. Upload the same sample 30 times. Read the history after each upload.
        3. Repeat the last read without another upload. Compare response sizes and API handling times in Grafana for the empty and populated histories, including both final reads.

=== "Task 2"

    !!! quote "Dashboard pagination"
        `app.py` calls `render_dashboard()` in `dashboard.py`. **Recent analyses** shows `history[:RECENT_LIMIT]`, the five newest rows. **History** already shows all rows. The customer wants to browse in place.

        1. Open the dashboard with 12 distinct analyses. Record the first five rows and the total.
        2. Try **Next** twice and **Previous** twice. Expect groups of five, five, and two without gaps or duplicates. Record the first missing control or incorrect row.
        3. Compare the browser steps with history requests in Grafana by timestamp. Only the browser can show which rows appeared.

### Reproduce the Issue

Use the **regular coding agent** for a test only, or follow the [manual checks](#steps-to-reproduce-manually). Give the agent the checked report and this request:

```text
Draft only a repeatable reproduction test for this report. Explain how
to run it, what failures mean, and which Grafana queries to use.
Leave the application and existing scenarios unchanged. Show me the diff
for review. Do not run anything.
```

Review the test before running it yourself. Use a dedicated training account, keep credentials out of the test, and record the revision, account alias, starting data, time zone, and run interval.

=== "Task 1"

    `tests/load/history.yml` already runs one virtual user with 30 uploads of a fixed sample. `runAnalysisJourney()` in `helpers/performance-flow.cjs` checks the history after each upload. It does **not** read twice before uploading or repeat the final read.

    Check that the proposed scenario and its helper add those three reads, validate successful responses, and report failures. Changing only the upload count won’t do this. [Run the reviewed scenario](#review-and-run-the-history-test) and compare [both metrics](#history-response-size).

=== "Task 2"

    Use a regular Playwright test in `tests/e2e/` or the [Artillery Playwright engine](../chapter-04/section-03.md#artillery-playwright-integration). Check browser availability, sign-in, the 12 known rows in **History**, and the five newest rows on the dashboard before testing [navigation](#check-dashboard-pagination). A failed login isn’t evidence of missing pagination.

    Use the [Chapter 04 GUI test runner](../chapter-04/section-03.md#run-the-gui-tests) or [run the reviewed Artillery scenario](#review-and-run-the-history-test). Save the first failure and the row order. You don’t need the [Playwright Test Agents](./section-05.md#playwright-test-agents) for this baseline.

### Summarize the Findings

Return to **Architect** with the reproduction steps, sanitized output, and observations. Ask for a report you can check against the customer’s words.

```text
Compare the issue with our results. What did we reproduce, what evidence
supports it, and what remains unclear? Separate facts from possible causes.
Draft a short prompt describing what users need and why. Don’t propose a fix.
```

These are example findings and prompts. Replace them with your observations, including anything you couldn’t reproduce.

=== "Task 1"

    **Example finding:** The response grew with the training account’s history. The last two reads returned similar amounts of data. Record the actual bytes and milliseconds for each comparison. How much of the customer’s wait occurs during transfer?

    Check that the handoff describes the need without prescribing an API design:

    ```text
    Let users check their five latest results quickly without downloading
    older analyses or images they haven’t asked to see. Keep the original
    images available when users need them.
    ```

=== "Task 2"

    **Example finding:** History showed 12 analyses. Recent analyses showed the newest five but had no **Next** button. What should happen if another analysis arrives while someone browses older results?

    Check that the handoff distinguishes the dashboard from History:

    ```text
    Let users browse earlier shifts in Recent analyses without leaving the
    dashboard. Show five results per page, newest first. Next and Previous
    should cover 12 results in groups of five, five, and two without gaps
    or duplicates. Preserve the totals and the full History view.
    ```

Review the steps, evidence, open questions, and prompt against the issue. Take them to [Section 03](./section-03.md#create-the-specification). Don’t implement a fix yet.

## Steps to Reproduce Manually

Choose the checks for your issue, then [summarize your findings](#summarize-the-findings).

=== "Task 1"

    [Connect Grafana to InfluxDB](../chapter-bonus/bonus-03.md#grafana). Start with an empty account for each run. [Check repeated refreshes](#check-repeated-refreshes) or [run the reviewed Artillery test](#review-and-run-the-history-test), then [compare the metrics](#history-response-size). Uploads remain in the account.

=== "Task 2"

    Start with exactly 12 distinct analyses. [Check dashboard pagination](#check-dashboard-pagination) directly or [run the reviewed Artillery scenario](#review-and-run-the-history-test) if you chose its browser engine.

### Review and Run the History Test

For Artillery only, check that the [generated scenario](#reproduce-the-issue) uses one virtual user and reports failed steps. Avoid concurrent traffic. Note the start time and run the following from the IrisLab root in the Dev Container, replacing the path with your reviewed scenario:

```bash
artillery run path/to/scenario.yml
```

Record the end time and time zone. For Task 1, expect 33 history reads: two before the uploads, 30 after individual uploads, and one final repeat. For Task 2, check the first failing browser step. Separate setup failures from the reported behavior.

### Check Repeated Refreshes

1. For Task 1, sign in to [IrisLab](http://localhost:8501) with a fresh training account. Note the time and reload the dashboard twice. Confirm both history requests in Grafana.
2. Upload `tests/samples/blue-eyes.png` one analysis at a time until **Recent analyses** reports more than five saved results. Use 30 for comparison with Artillery.
3. Reload twice without uploading anything. Record the times, total, and visible rows. Keep this interval separate from the Artillery run.
4. Compare the responses below. Streamlit calls the API on the server, so browser traffic alone doesn’t measure the API response.

### History Response Size

In [Grafana](http://localhost:3001), open **Explore**, select **InfluxDB**, and set the time range to your run. Use this Flux query to isolate history response sizes:

```flux
from(bucket: "api_metrics")
    |> range(start: v.timeRangeStart, stop: v.timeRangeStop)
    |> filter(fn: (r) => r._measurement == "api_requests" and r._field == "response_bytes")
    |> filter(fn: (r) => r.method == "GET" and r.endpoint == "/api/v1/analyses")
```

`response_bytes` records the declared `Content-Length` without HTTP headers. Responses without a declared length have no size value. The series identify client IPs, not accounts. Match successful reads to the isolated account’s test timestamps. If other traffic overlaps, repeat the check rather than attributing those points to the account.

To keep a copy, choose **Dashboards → New → New dashboard → Add visualization** and select **InfluxDB**. Paste the query, choose **Time series**, and name the panel **History response size**. Set **Unit** to **bytes (IEC)** and **Show points** to **Always**. In the legend, **Last** shows the latest size and **Total** sums responses in the interval for each client IP. Save the training dashboard yourself, not through MCP.

Compare the two reads before and after the uploads. Replace `response_bytes` with `duration_ms` for the same interval. This measures API handling time, not the customer’s full wait. Record both even if only one changes.

### Check Dashboard Pagination

1. For Task 2, sign in to [IrisLab](http://localhost:8501). Record all 12 distinct analyses in **History**. Return to the dashboard and check the total and five newest rows under **Recent analyses**.
2. Check that **Previous** can’t take you past the first page. If navigation is missing, record the missing controls and stop. The remaining steps describe the requested behavior.
3. Select **Next** twice. Expect five older rows, then the last two, without gaps or duplicates. You shouldn’t be able to advance further.
4. Select **Previous** twice. Verify the same rows in the same order, unchanged totals, and all 12 rows in **History**.
