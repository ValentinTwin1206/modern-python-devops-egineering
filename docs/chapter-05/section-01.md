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
├── tests/load/history.yml                # Repeatable workload
└── services/api/src/irislab_api/
	├── api/routes/analysis.py            # History endpoint
	├── api/middleware/metrics_middleware.py  # Request measurements
	└── services/analysis.py              # Loads saved analyses
```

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

In the IrisLab workflow, the **Architect** is a read-only [custom agent](./section-06.md#custom-agents) that investigates issues and helps plan changes. It reads the issue and comments through the **GitHub MCP server** and traces the request through the local code. Through the **Grafana MCP server**, it can inspect logs and metric panels and create visualizations in Grafana Explore without changing shared dashboards. For this exercise, ask it to stop after the investigation.

### Choosing Relevant Context

**Context engineering** means choosing the information an agent needs for a specific task. For this investigation, provide the customer report, the current project code and measurements from a known test run.

For example, the customer sees five results. That tells you what their application displays, but not what the API sends. Ask the agent to distinguish what the customer reported from what it can verify.

## Development Workflow

### Read the Report

Read the issue yourself first. Write down the two symptoms, the steps to reproduce them and one question you would ask the customer. Keep possible causes separate from these notes.

### Trace the Request

Open `irislab-compose-project` in VS Code. For this first exercise, paste the example issue into a read-only chat and attach the [Chapter 4 Grafana measurements](../chapter-04/section-02.md#history-response-size) if you have them. Once you’ve [configured the Architect](./section-06.md#configure-custom-agents) and both MCP servers, give it the issue URL, the Grafana dashboard URL and the test time range instead.

```text
Investigate the customer report without changing files or posting to GitHub.
Summarize the symptoms. Trace GET /api/v1/analyses from the route to storage
and back to the client. Cite the files, functions and lines you followed.
Explain the most likely cause of each symptom and what evidence supports it.
Separate confirmed findings from assumptions. If measurements are missing,
say what you would measure next. Do not propose a fix yet.
```

### Verify the Findings

1. Open the cited files. Check that the history route calls the functions the agent named.
2. Compare the first and last history reads from the [Artillery test](../chapter-04/section-03.md#run-the-history-test). In Grafana **Explore**, run the Chapter 4 query once with `response_bytes` and again with `duration_ms`. Keep the same time range. The second query shows API handling time, not the full wait the customer experienced.
3. Compare the test with the customer's steps. Artillery uploads a sample before each read. The customer also refreshes without uploading anything. Repeat that check before drawing a conclusion.

Give Alice a short investigation note with the **confirmed observations**, **likely cause** and **open questions**. Use the reviewed findings as input to the [specification](./section-05.md), not as approval to change the code.
