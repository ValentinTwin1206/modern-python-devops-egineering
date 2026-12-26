# Introduction to AI-SDLC

**AI-assisted software development life cycle (AI-SDLC)** means using AI throughout the process of developing and maintaining software. An assistant can help a team understand a customer report, investigate the cause, plan a change, write and test code, and check the result after release. The team decides what to build and whether the evidence shows that it works.

## Applied Project

Six months after IrisLab went live, Alice receives a report from a customer who uses the API. She asks Bob to investigate before the team proposes a change.

!!! quote "Loading our analysis history is slow and uses more data than expected"
	We use the IrisLab API to show our staff the five most recent analysis results. When we started using IrisLab, the list appeared almost immediately. Now we often wait several seconds for it to load.

	Our network monitor also shows tens of megabytes downloaded each time we refresh the list. We see this even when nobody has submitted a new analysis. We can't explain where all that traffic comes from.

	**How to reproduce**

	1. Sign in with an account that has several weeks of saved analyses.
	2. Request the history with `GET /api/v1/analyses` and note the time and data downloaded.
	3. Repeat the request without adding any analyses. Then try the same steps with a new account.

	**What we expected:** Checking our latest results should be quick and use little data. With a new account it still is. Could you investigate the difference?

### Project Layout

Start with the project overview and the tools from Chapter 4. Use the route and service to check what happens during a history request.

```text
irislab-compose-project/
├── README.md                             # Project overview
├── tests/load/
│   └── helpers/performance-flow.cjs       # Login, upload and history checks
└── services/api/src/irislab_api/
	├── api/routes/analysis.py            # History endpoint
	├── api/middleware/metrics_middleware.py  # Request measurements
	└── services/analysis.py              # Loads saved analyses
```

!!! info "Generated history tests"
	Neither `history-repro.yml` nor `history.yml` is required to start. The Developer creates `tests/load/history-repro.yml` during the investigation. After review, the Developer can save the approved scenario as `tests/load/history.yml`. If that file already exists, compare the two instead of overwriting it.

## Building Blocks

### Understanding the SDLC

The **SDLC** describes how a team takes a request from the first report to a verified change. The stages can repeat. For example, a test may reveal that the team misunderstood the request and needs to ask the customer another question.

| Stage | How AI can help | What the team decides |
|---|---|---|
| Investigation | Summarize the issue and trace the request through the code. | Which observations can we reproduce? |
| Specification and planning | Draft acceptance criteria and compare approaches. | What should change, and what must keep working? |
| Implementation | Suggest a small change and matching tests. | Does the change follow the approved plan? |
| Testing and review | Compare test results and flag missing cases. | Is the evidence strong enough to release? |
| Monitoring and acceptance | Compare measurements before and after release. | Does the customer confirm the improvement? |

### Assistants and Agents

A **coding assistant** can explain a function you paste into chat. An **agent** can use tools to find that function, follow its calls and gather evidence. What it can do depends on the tools and permissions you give it.

The **Architect** and **Developer** are [custom agents](./section-06.md#custom-agents). The Architect reads issues through GitHub MCP, traces requests through local code and generates Grafana Explore links. The Developer writes the Artillery test. You review and run it yourself. Grafana access stays read-only: opening a link runs the query without saving a dashboard.

### Choosing Relevant Context

**Context engineering** means choosing the information an agent needs for a specific task. For this investigation, provide the customer report, the current project code and measurements from a known test run.

For example, the customer sees five results. That tells you what their application displays, but not what the API sends. Ask the agent to distinguish what the customer reported from what it can verify.

## Development Workflow

### Read the Report

Read the issue yourself first. Write down the two symptoms, the steps to reproduce them and one question you would ask the customer. Keep possible causes separate from these notes.

### Trace the Request

Open `irislab-compose-project` in VS Code. [Connect GitHub and Grafana MCP](./section-02.md#development-workflow) and [configure the Architect](./section-06.md#configure-custom-agents). Select **Architect** in Chat. Give it the GitHub issue URL or paste the customer report above.

```text
Investigate the customer report without changing files or posting to GitHub.
Summarize the symptoms. Trace GET /api/v1/analyses from the route to storage
and back to the client. Cite the files, functions and lines you followed.
Explain the most likely cause of each symptom and what evidence supports it.
Separate confirmed findings from assumptions. If measurements are missing,
say what you would measure next. Do not propose a fix yet.
```

### Generate the History Test

Switch to **Developer**. Give it the customer report and the Architect’s findings. Approve only the creation of the reproduction test.

```text
Based on this issue, create only tests/load/history-repro.yml. Use the
Playwright setup from moderation.yml and reuse runAnalysisJourney from
helpers/performance-flow.cjs. Start one user, upload the same sample 30
times and check the history after each upload. Fail the run if the user
fails. Explain which part of the report this does not reproduce.
Do not run the test or change the application.
```

[Review and run the history test](#review-and-run-the-history-test), then give the Architect the recorded test interval.

### Generate the Grafana Visualization

Switch back to **Architect**. Give it the test interval and the UID of the [InfluxDB data source](../chapter-04/section-02.md#grafana). Ask it to derive the queries from the middleware rather than guessing metric names.

```text
Use the issue and the API metrics middleware to create two Grafana Explore
links via MCP for this interval. Plot the body size and API handling time
of each GET /api/v1/analyses separately. Exclude uploads, keep individual
requests and show the Flux queries. Do not save or modify dashboards.
```

Open both links. Check for 30 history reads from the test client. If points are missing or there are extra reads, check the interval, client IP and backend logs before comparing values.

### Verify the Findings

1. Open the cited files. Check that the history route calls the functions the agent named.
2. Compare the first and last Artillery reads in both charts. `duration_ms` measures API handling time, not the customer’s full wait.
3. Artillery uploads before every read. Follow the [manual steps](#steps-to-reproduce-manually) to check whether a refresh still transfers a similar number of bytes when nothing changed.

Give Alice a short investigation note with the **confirmed observations**, **likely cause** and **open questions**. Use the reviewed findings as input to the [specification](./section-05.md), not as approval to change the code.

## Steps to Reproduce Manually

Start with the [Chapter 4 setup](../chapter-04/section-03.md#prepare-the-setup) and connect [Grafana to InfluxDB](../chapter-04/section-02.md#grafana). Use Artillery to measure how responses change as the history grows, or [check repeated refreshes](#check-repeated-refreshes) without Artillery or an agent.

### Review and Run the History Test

Review the [generated scenario](#generate-the-history-test) before running it. Check for `arrivalCount: 1`, `uploads: 30`, `fixedSample: 1` and the condition `vusers.failed == 0`. The helper gives each upload of `blue-eyes.png` a new filename and checks that it appears in the history. Keeping the image fixed lets you vary the number of saved analyses without varying the image size.

Use a fresh test account if possible. The 30 analyses remain in its history. Avoid other activity on the account during the run. From the repository root in the [Dev Container](../chapter-04/section-03.md#create-the-environment), note the start time and run:

```bash
artillery run tests/load/history-repro.yml
```

Record the end time and time zone. Check that one user completed the scenario without failures. Use this interval to [generate the Grafana visualization](#generate-the-grafana-visualization) or [run the query yourself](#history-response-size).

### Check Repeated Refreshes

1. Sign in to [IrisLab](http://localhost:8501) with a fresh test account. Note the time and reload **Dashboard** twice. Each load asks the API for the history.
2. Upload `tests/samples/blue-eyes.png` one analysis at a time until **Recent analyses** reports more than five saved results. Use 30 for a closer comparison with Artillery.
3. Reload **Dashboard** twice without uploading anything. Note the times and the number of visible results. Keep this interval separate from the Artillery run.
4. Compare the response sizes at those times using the query below. Streamlit makes the API request on the server, so browser traffic alone does not measure the API response.

### History Response Size

In [Grafana](http://localhost:3001), open **Explore**, select **InfluxDB** and set the time range to the manual check or the Artillery run. Run this Flux query and compare it with the Architect’s query:

```flux
from(bucket: "api_metrics")
	|> range(start: v.timeRangeStart, stop: v.timeRangeStop)
	|> filter(fn: (r) => r._measurement == "api_requests" and r._field == "response_bytes")
	|> filter(fn: (r) => r.method == "GET" and r.endpoint == "/api/v1/analyses")
```

Each point represents one history response with a declared `Content-Length`. `response_bytes` excludes HTTP headers. Responses without a declared length have no size value. The series are grouped by client IP, not account.

To keep a copy in your own training dashboard, choose **Dashboards > New > New dashboard > Add visualization** and select **InfluxDB**. Paste the query, choose **Time series** and name the panel **History response size**. Set **Unit** to **bytes (IEC)** and **Show points** to **Always**. In the legend, **Last** shows the latest response size and **Total** sums all responses in the interval for each client IP. Save the dashboard yourself, not through MCP.

Compare the two refreshes before and after the uploads. Does the body grow as history grows? Replace `response_bytes` with `duration_ms` to compare handling times for the same reads. Report what you measured, even if you cannot reproduce the customer’s exact delay.
