# Introduction to AI-SDLC

**AI-assisted software development life cycle (AI-SDLC)** means using AI throughout the process of developing and maintaining software. An assistant can help a team understand a customer report, investigate the cause, plan a change, write and test code, and check the result after release. The team decides what to build and whether the evidence shows that it works.

The **SDLC** describes how a team takes a request from the first report to a verified change. The stages can repeat. For example, a test may reveal that the team misunderstood the request and needs to ask the customer another question.

| Stage | How AI can help | What the team decides |
|---|---|---|
| Investigation | Summarize the issue and trace the request through the code. | Which observations can we reproduce? |
| Specification and planning | Draft acceptance criteria and compare approaches. | What should change, and what must keep working? |
| Implementation | Suggest a small change and matching tests. | Does the change follow the approved plan? |
| Testing and review | Compare test results and flag missing cases. | Is the evidence strong enough to release? |
| Monitoring and acceptance | Compare measurements before and after release. | Does the customer confirm the improvement? |

## Applied Project

In the sections ahead, you’ll follow two GitHub issues for IrisLab through every stage of the AI-SDLC, from the initial investigation to customer acceptance. The first reports slow API responses. The second asks for a way to browse older analyses on the dashboard.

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

The project continues the irislab-api sources from [Chapter 4](./../chapter-04/index.md). The two Github issues mainly focus on chnages of the following folders.

```text
irislab-compose-project/
├── README.md                             # Project overview
├── tests/load/
│   └── helpers/performance-flow.cjs      # Login, upload and history checks
├── services/frontend/                    # Streamlit dashboard
└── services/api                          # FastAPI backend 
```

## Building Blocks

This overview introduces the tools and concepts you’ll explore in more detail as you work through the two IrisLab issues in later sections.

### Assistants and Agents

When you investigate slow API responses in IrisLab, you can ask a **coding assistant** to explain a function you share in chat. If you’re not sure where to start, an **agent** can use tools to find the function that handles the history request and trace the calls it makes.

A **custom agent** has instructions and tools tailored to a specific role. For example, the **Architect** can trace the request without changing the code. [Section 03](./section-03.md#custom-agents) shows how to configure all three IrisLab roles in VS Code.

| Agent | Role in IrisLab |
|---|---|
| Architect | Traces the history request through the code and plans changes. |
| Developer | Writes tests and implements changes you approve. |

### Test Agents

[Playwright Test Agents](./section-04.md#playwright-test-agents) help test the IrisLab dashboard. The **Planner** outlines the steps, the **Generator** writes the browser test, and the **Healer** suggests fixes when it fails.

!!! info "Configure Playwright Agents"
	Check [Section 04](./section-04.md) how to configure Playwright Test Agents

### Code Review Agents

Alibaba's [Open Code Review](./section-05.md) is an opensource code review CLI tool based on an deterministic review pipeline and ai-assisted reasoning. With it's integration with local coding agents it is a powerfull addon for final code reviews.

### Model Context Protocol

The [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) gives agents a standard way to use tools outside the editor. Each **MCP server** provides tools for a particular service. 

In Docker Desktop, the [Docker MCP Gateway](https://docs.docker.com/ai/mcp-catalog-and-toolkit/mcp-gateway/) connects VS Code to several servers and sends each request to the right one.

| MCP server | What the agent can do in IrisLab |
|---|---|
| GitHub | Read the customer’s issue and follow-up comments. |
| Grafana | Create a link to a chart of history response sizes without saving a dashboard. |
| Context7 | Look up the documentation for the project’s version of FastAPI. |
| MongoDB | Check the sizes of stored images without downloading them. |

The [Architect](./section-03.md#custom-agents) investigates the GitHub issue using read-only MongoDB and Grafana tools. The [Developer](./section-03.md#custom-agents) writes the Artillery test. You review and run it yourself.

!!! info "Configure MCP Server"
	Check [Bonus](./bonus.md) how to configure the relevenat MCP Servers

## Development Workflow

### Configure MCP Servers

Open `irislab-compose-project` in VS Code. Follow the [Bonus section](./bonus.md#configure-the-gateway-in-vs-code) to connect GitHub, Grafana, and MongoDB through the Docker MCP Gateway. Use the checks in each server’s tab to verify the connection.

### Configure the Building Blocks

To configure custom agents follow the next steps.

1. Open `.github/agents/` at the project root. The folder contains the `.agent.md` files for the **Architect**, **Developer**, and **Reviewer** described in [Section 03](./section-03.md#custom-agents).
2. In **Chat → Configure Tools**, select the read-only GitHub, Grafana, and MongoDB tools listed in the Architect example.
3. Run `Chat: Open Customizations` from the Command Palette. Check that all three roles appear under **Agents**.

### Analyse the Issue

Read your [assigned issue](#applied-project). Note what happens now, what the customer expects, and one question you would ask them. Start a new chat, select **Architect**, and replace `<number>` with the GitHub issue number. Use the same prompt for either task.

```text
Investigate GitHub issue #<number> and its comments. Summarize the problem
and the expected behavior. Give the Developer steps to reproduce it with
Artillery and explain what to visualize in Grafana. Cite the relevant code.
Don’t run tests, change files, or propose a fix.
```

The tabs show example Architect reports, not test results. Check the code references in your own report before passing it to the Developer.

=== "Task 1"

	!!! quote "Bug report: Slow API responses"

		**Problem:** The customer displays only five results, but loading them takes longer and transfers more data as the history grows. They expect a quick refresh, even with many saved analyses.

		**Reproduce with Artillery:**

		1. Start one virtual user with an empty history. Request `GET /api/v1/analyses` twice.
		2. Upload the same sample 30 times. Request the history after each upload.
		3. Repeat the last request without uploading anything. Compare the two reads of the unchanged history.

		**Grafana:** Plot response size and API handling time for each history request. Compare the empty and full histories, then check whether the last two responses transfer similar amounts of data.

=== "Task 2"

	!!! quote "Feature request: Dashboard pagination"

		**Problem:** The customer can see the five newest analyses but cannot reach older ones from **Recent analyses**. They want to browse five results at a time.

		**Reproduce with Artillery:**

		1. Use Artillery’s [Playwright engine](../chapter-04/section-03.md#artillery-playwright-integration) to open the dashboard with a training account that has 12 distinct analyses.
		2. Check for the five newest results. Try **Next** twice, then **Previous** twice. Expect pages of five, five, and two results, with no gaps or duplicates.
		3. If a control is missing or a page shows the wrong results, record the first failing step.

		**Grafana:** Plot history requests during the test. Compare their timestamps with the browser steps. The chart shows when the API was called, not which results the user could see.

### Reproduce the Issue

Switch to **Developer** in the same chat. If you start a new chat, include the Architect’s report.

```text
Use the Architect’s plan to create a repeatable test and prepare the queries
for the charts. Explain how to run the test and compare the results with
the customer’s expectations. Leave the application unchanged.
Wait for my approval before running the test.
```

Choose your task and check the Developer’s work against the Architect’s report.

=== "Task 1"

	- **Artillery:** Check that the test requests the history before and after uploads, then repeats the last request without another upload.
	- **Grafana:** Check that the charts show response size and API handling time for each history request.

=== "Task 2"

	- **Artillery:** Check that the Playwright steps record which results appear and where navigation stops.
	- **Grafana:** Match history requests to the browser steps by timestamp. Only the browser test shows which results the user saw.

### Summarize the Findings

Switch back to **Architect**. Share the test output and your observations from Grafana. Ask for a short report and a prompt you can use in the next section.

```text
Compare the issue with our test results. What did we reproduce, what
evidence supports it, and what remains unclear? Separate facts from
possible causes. Draft a short prompt describing what users need and why.
Don’t propose a solution or change the application.
```

These examples illustrate possible findings. Use your own measurements, even if you couldn’t reproduce the reported problem.

=== "Task 1"

	!!! quote "Slow API responses"
		**Finding:** The customer needs only five results, but the response grew as we added analyses. The last two requests transferred about the same amount of data even though nothing changed.

		**Open question:** How much of the delay occurs during transfer? Grafana’s `duration_ms` measures API handling time, not the customer’s full wait.

	**Handoff prompt:**

	```text
	Let users check their five latest results quickly without downloading
	older analyses or images they haven’t asked to see. Keep the original
	images available when users need them.
	```

=== "Task 2"

	!!! quote "Dashboard pagination"
		**Finding:** The test account had 12 analyses. The browser showed the five newest results, but there was no **Next** button. We couldn’t reach the other seven from the list.

		**Open question:** What should happen if a new analysis arrives while someone is browsing older results?

	**Handoff prompt:**

	```text
	Let users review analyses from earlier shifts without leaving the
	dashboard. Show five results per page, newest first. Next and Previous
	should let users browse all 12 results in groups of five, five, and two
	without skipping or repeating results.
	```

Check the report against your evidence and the prompt against the customer’s request. Take the reviewed prompt and any open questions to [Section 02](./section-02.md). Do not implement a fix yet.

## Steps to Reproduce Manually

Choose your task to check what the customer reported. You can use the dashboard directly or run the Developer’s Artillery test yourself. Record what you observe so you can [summarize your findings](#summarize-the-findings).

=== "Task 1"

	Start with an empty history and [connect Grafana to InfluxDB](../chapter-04/section-02.md#grafana).

	- **Dashboard:** [Check repeated refreshes](#check-repeated-refreshes) before and after uploading samples.
	- **Artillery:** [Review and run the test](#review-and-run-the-history-test). Expect 33 history requests: two before the uploads, one after each of the 30 uploads, and one final repeat. The uploads remain in the account.

	For either method, [compare response sizes and handling times](#history-response-size) in Grafana.

=== "Task 2"

	Start with exactly 12 distinct analyses.

	- **Dashboard:** [Check dashboard pagination](#check-dashboard-pagination) using **Next** and **Previous**.
	- **Artillery:** Check that the test records which results appear and where navigation stops. Then [review and run the test](#review-and-run-the-history-test).

### Review and Run the History Test

Check that the [generated scenario](#reproduce-the-issue) uses one virtual user and reports failed steps. Use a dedicated training account and avoid other activity during the run.

From the repository root in the [Dev Container](../chapter-04/section-03.md#create-the-environment), note the start time. Replace `path/to/scenario.yml` with the scenario path from the Developer’s response:

```bash
artillery run path/to/scenario.yml
```

Record the end time and time zone. If a step failed, check whether it reproduced the issue or the test setup failed. Use this interval to [compare the charts with the test output](#reproduce-the-issue). For Task 1, you can also [check the response size manually](#history-response-size).

### Check Repeated Refreshes

!!! info "Task 1 only"
	Compare two refreshes before uploading samples with two more afterward.

1. Sign in to [IrisLab](http://localhost:8501) with a fresh test account. Note the time and reload **Dashboard** twice. Each load asks the API for the history.
2. Upload `tests/samples/blue-eyes.png` one analysis at a time until **Recent analyses** reports more than five saved results. Use 30 for a closer comparison with Artillery.
3. Reload **Dashboard** twice without uploading anything. Note the times and the number of visible results. Keep this interval separate from the Artillery run.
4. Compare the response sizes at those times using the query below. Streamlit makes the API request on the server, so browser traffic alone does not measure the API response.

### History Response Size

!!! info "Task 1 only"
	Use the time range of your manual check or Artillery run.

Open **Explore** in [Grafana](http://localhost:3001) and select **InfluxDB**. Run this Flux query and compare it with the Developer’s query if available:

```flux
from(bucket: "api_metrics")
	|> range(start: v.timeRangeStart, stop: v.timeRangeStop)
	|> filter(fn: (r) => r._measurement == "api_requests" and r._field == "response_bytes")
	|> filter(fn: (r) => r.method == "GET" and r.endpoint == "/api/v1/analyses")
```

Each point represents one history response with a declared `Content-Length`. `response_bytes` excludes HTTP headers. Responses without a declared length have no size value. The series are grouped by client IP, not account.

To keep a copy in your own training dashboard, choose **Dashboards > New > New dashboard > Add visualization** and select **InfluxDB**. Paste the query, choose **Time series** and name the panel **History response size**. Set **Unit** to **bytes (IEC)** and **Show points** to **Always**. In the legend, **Last** shows the latest response size and **Total** sums all responses in the interval for each client IP. Save the dashboard yourself, not through MCP.

Compare the two refreshes before and after the uploads. Does the body grow as history grows? Replace `response_bytes` with `duration_ms` to compare handling times for the same reads. Report what you measured, even if you cannot reproduce the customer’s exact delay.

### Check Dashboard Pagination

!!! info "Task 2 only"
	Open [IrisLab](http://localhost:8501) with a training account that has exactly 12 distinct analyses. If a control is missing, record where you stopped.

1. Under **Recent analyses**, check for the five newest results. **Previous** should not take you past the first page.
2. Select **Next** twice. Expect five older results, then the last two, with no gaps or duplicates. You should not be able to advance further.
3. Select **Previous** twice. Check that each page shows the same results as before.
