# AI-Assisted Implementation

AI-assisted implementation starts with a clear task and an understanding of how the application works today. In this section, you’ll use the previous [plan](./section-05.md) to guide an AI coding assistant as you identify what to reuse, work through one task at a time, and review each change against the specification.

## Applied Project

In this walkthrough, you’ll add **pagination** to the [IrisLab dashboard](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/frontend/app.py). Instead of seeing only their five most recent analyses, users will be able to browse their full history with **Previous** and **Next**.

You’ll use five [building blocks](#building-blocks) to implement the feature:

1. **Spec Kit tasks** set the order of work.
2. The **contribution guide** explains how to work on a feature branch.
3. **Frontend instructions** and design guidelines help you reuse dashboard components.
4. **Custom agents** divide the work between planning, implementation, and review.
5. **Agent skills** help you assess the request and trace the five-entry limit.

### Project Layout

The following tree shows the main files and folders used in this walkthrough.

```text
irislab-compose-project/
├── CONTRIBUTING.md                       # Team workflow
├── .github/
│   ├── agents/                           # Proposed roles
│   │   ├── architect.agent.md
│   │   ├── developer.agent.md
│   │   └── reviewer.agent.md
│   └── skills/                           # Proposed skills
│       ├── issue-assessment/SKILL.md
│       └── trace-data/SKILL.md
├── clients/cli/skills/irislab-cli/SKILL.md  # Existing CLI skill
├── specs/001-history-pagination/
│   ├── spec.md                           # Expected behavior
│   ├── plan.md                           # Technical decisions
│   └── tasks.md                          # Work in order
└── services/
	├── frontend/
	│   ├── AGENTS.md                     # Proposed frontend instructions
	│   ├── DESIGN.md                     # Proposed dashboard design guidelines
	│   ├── app.py                        # Dashboard and history list
	│   └── api/client.py                 # HTTP client
	└── api/src/irislab_api/
		├── api/routes/analysis.py        # FastAPI endpoint
		└── services/analysis.py          # Loads the user's analyses
```

## Building Blocks

Here’s how to prepare each building block for your project.

To get started, open `irislab-compose-project` in VS Code and select **Copilot** in Chat.

### Spec Kit Tasks

Spec Kit breaks a feature into small tasks. Each task describes one step in the implementation. The list shows where to start and helps you track progress.

Open `specs/001-history-pagination/` and locate `spec.md`, `plan.md`, and `tasks.md`. Identify the first unfinished pagination task and any steps it depends on. Use the IDs from your generated list rather than copying these examples:

```markdown
- [ ] T001 Track the current history page in Streamlit session state.
- [ ] T002 Display up to 10 analyses per page, newest first.
- [ ] T003 Show the page number and add Previous and Next buttons.
```

### Contribution Guide

The [IrisLab contribution guide](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/CONTRIBUTING.md#workflow-github-flow) explains how the team organizes changes in Git. Unlike `tasks.md`, `CONTRIBUTING.md` applies to every feature in the repository. For pagination, work on a short-lived branch. Since the API already returns the full history, you can keep the pull request focused on the frontend.

Read **Workflow: GitHub Flow** in `CONTRIBUTING.md`. In the VS Code branch picker, select the feature branch from the previous section. If Spec Kit did not create one, choose **Create new branch from...**, select `main`, and enter a name such as `feat/history-pagination`.

### Custom Agents

A **custom agent** is a version of Copilot configured for a specific role, such as planning a feature or reviewing code. You define each role in its own `.agent.md` file. The YAML header names the agent and can limit which tools it uses, while the Markdown below describes its responsibilities. For example, the Reviewer can read and search files, but only the Developer can edit them or run commands.

Create `.github/agents/` and save each example in the file named in its tab.

=== "Architect"

	Save as `architect.agent.md`.

	```markdown
	---
	name: Architect
	description: Assess an IrisLab issue and compare the plan with the code.
	tools: [read, search, request_agent_handoff]
	---
	List affected files, acceptance criteria, and open questions in chat.
	Do not edit files. Once the user approves a task, call request_agent_handoff:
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
	Read the specification, plan, and frontend instructions.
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

Run `Chat: Open Customizations` from the Command Palette and check that all three roles appear under **Agents**. Keep command approvals enabled for the Developer.

!!! info "handoff"
    For an optional [handoff](https://code.visualstudio.com/docs/agent-customization/custom-agents#_handoffs), enable `chat.agentHost.handoffs.enabled` in User Settings and start a new chat. If the setting is unavailable, omit `request_agent_handoff` and the handoff instructions from the Architect example. Switch to the Developer manually instead.

### Agent Skills

An **agent skill** describes **how to complete a task**. While a custom agent defines a role, a skill gives that agent a set of steps it can reuse. You write the steps once in `SKILL.md` instead of repeating them in every prompt.

A skill does not grant extra tools. The Architect can read these instructions, but it cannot run the commands because its role does not allow command execution.

Create `issue-assessment/` and `trace-data/` under `.github/skills/`. Save each example as `SKILL.md` in the matching folder. The `name` must match the folder name.

=== "issue-assessment"

    Compares the request with the current dashboard and the approved plan, then drafts a GitHub comment.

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

=== "trace-data"

    Follows the analysis history from Streamlit to FastAPI to find out where the five-entry limit comes from.

	```markdown
	---
	name: trace-data
	description: Trace a dashboard value from Streamlit to FastAPI.
	---
	1. Find the function that displays the value.
	2. Follow the client call to the API route and service.
	3. Explain where the data is filtered or limited. Do not edit files.
	```

### Frontend Instructions

An **instruction** is a rule that tells a coding agent how to work in your project. You can save rules that apply across frontend features in `services/frontend/AGENTS.md` instead of repeating them in every prompt. For example, an instruction to reuse existing controls guides the agent to use Streamlit buttons for **Previous** and **Next**. The requirement to show ten analyses per page belongs in `spec.md` because it applies only to the history list.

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

### Assess the Request

Select **Architect** in a new chat. Attach `spec.md`, `plan.md`, and `tasks.md` from the feature directory. Ask the Architect to compare the original request with the existing plan, not to generate a second plan.

```text
/issue-assessment I can see only my five latest analyses. I want to browse
my full history, newest first, ten analyses at a time.
```

### Locate the Limit

In the same chat, ask the Architect to explain the evidence behind the draft comment.

```text
/trace-data Why does Recent analyses show only five entries?
Which functions can we reuse, and which file needs to change?
```

The key line is `reversed(history[-5:])` in `render_dashboard()`. It selects five entries **before** reversing them. Replacing five with ten would still hide every older analysis.

### Delegate Approved Work

Check the draft against `spec.md` and resolve open questions. Keep the comment in chat unless you decide to publish it yourself. Approve the first task separately, review the handoff prompt, and select **Start implementation**. The Developer inherits the chat history.

If you switch manually, give the **Developer** the same three feature files and the approved task ID. With either approach, attach `CONTRIBUTING.md` and the frontend files `AGENTS.md` and `DESIGN.md`.

### Implement Tasks Sequentially

Follow `plan.md` and the frontend instructions. Give the Developer each task separately, starting with the page number because both the list and the buttons depend on it.

1. **Remember the page (T001).** Start on page 1. Keep the current page in `st.session_state["history_page"]` so Streamlit remembers it when the dashboard reruns.
2. **Display one page (T002).** Keep the original list for `render_metrics()`. Read the history newest first for display, select the current page's ten entries, and reuse the existing analysis cards. Keep the empty-history message.
3. **Add navigation (T003).** Replace the five-entry caption with a label such as **Page 2 of 3**. Use `st.button` for **Previous** and **Next**. Follow `spec.md` for button behavior on the first and last pages.

### Mark Completed Tasks

After each task, ask the Developer to summarize the change and mark only that task complete in `tasks.md`. If the proposed change touches FastAPI or adds a dependency, pause and compare it with `plan.md` before moving on.

### Review Changes Independently

Start a **new chat** with the **Reviewer** so it does not inherit the Developer's reasoning. Attach the diff, `spec.md`, and `plan.md`. Ask for findings in chat, not edits.

```text
Does the dashboard still use the full history for metrics and only one
page for the analysis cards? Cite the file and line for any mismatch.
```
