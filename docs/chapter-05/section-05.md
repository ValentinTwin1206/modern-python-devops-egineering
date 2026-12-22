# Specification-Driven Development

Specification-driven development separates *what users need* from *how the team builds it*. A specification describes the expected behavior and gives the team a way to check the result. The technical plan can change while the requirements stay the same.

## Applied Project

IrisLab uses [GitHub Spec Kit](https://github.com/github/spec-kit) as a framework for **spec-driven development**. Spec Kit ships with the Specify CLI, which adds Markdown templates, scripts, and agent skills to the project. These skills guide coding agents such as GitHub Copilot, Claude Code, and Codex through writing a specification, preparing a technical plan, and breaking the work into tasks.

!!! info "Introducing Pagination"
	The [IrisLab dashboard](https://github.com/ValentinTwin1206/irislab-compose-project/blob/main/services/frontend/app.py) currently shows only the five most recent analyses. This walkthrough adds **pagination** so users can browse their full history, 10 analyses at a time, with **Previous** and **Next**.

### Project Layout

The following tree shows the main files for the pagination example. The comments identify the command that creates each file or directory.

```text
irislab-compose-project/
├── .github/skills/
│   └── speckit-*/SKILL.md         # specify init
├── .specify/
│   ├── scripts/                   # specify init
│   ├── templates/                 # specify init
│   ├── memory/
│   │   └── constitution.md        # /speckit-constitution
│   └── feature.json               # /speckit-specify
└── specs/001-history-pagination/
	├── spec.md                    # /speckit-specify
	├── checklists/
	│   ├── requirements.md        # /speckit-specify
	│   └── ux.md                  # /speckit-checklist (optional)
	├── plan.md                    # /speckit-plan
	├── research.md                # /speckit-plan
	├── data-model.md              # /speckit-plan (if needed)
	├── contracts/                 # /speckit-plan (if needed)
	├── quickstart.md              # /speckit-plan
	└── tasks.md                   # /speckit-tasks
```

The constitution applies to the whole project. Each feature gets its own directory under `specs/`.

## Building Blocks

### Overview

Spec Kit provides templates, scripts, and skills that guide a coding agent from a feature description to working code. It stores the specification, plan, and tasks as Markdown files in the repository.

Spec Kit supports a **Git-based workflow**. You can commit and review these files alongside the code they describe. The optional Git extension can also create a branch for each feature, such as `001-history-pagination`.

| Building Block | Role | IrisLab Example |
|----------------|------|-----------------|
| Project constitution | Sets rules for every feature. | Test changes to user-facing behavior. |
| Specification | Describes what users can do. | Select **Next** to see older analyses. |
| Plan | Explains how to build the feature. | Store the history page number in Streamlit's `st.session_state`. |
| Tasks | Break the plan into steps. | Add the navigation buttons and test the first and last pages. |

### When to Use Spec Kit?

Spec Kit is a good fit for features with several user scenarios, changes that affect multiple components, or work shared across a team. For example, what happens when a user reaches the last page? Should **Next** disappear or stay visible but disabled? A specification makes that decision explicit before implementation starts.

For a typo, a small style change, or a bug with a clear cause and an existing test, the full workflow is usually overkill. A short description and a focused test are often enough.

### Tradeoffs

#### Pros

- ✅ Makes expected behavior and edge cases clear before coding starts.
- ✅ Lets the team change the technical approach without rewriting the requirements.
- ✅ Gives developers and reviewers the same acceptance criteria.
- ✅ Helps the agent plan for dependencies, interface changes, compatibility, and release order when even a small feature spans several independently released components.

#### Cons

- ⚠️ Writing and reviewing several files takes time, especially for small changes.
- ⚠️ The specification, plan, and tasks can fall out of sync as requirements change.
- ⚠️ A coding agent may fill in missing details with assumptions that need review.

## Development Workflow

### Installation

This walkthrough uses the GitHub Copilot integration. Start with a clean working tree and run the [Specify CLI](https://github.github.io/spec-kit/installation.html) from the project root. The `--here` option uses the current directory.

```bash
uvx --from specify-cli specify init --here --integration copilot
```

!!! info "Created"
	`.github/skills/speckit-*/SKILL.md` files tell Copilot how to run each command. The `.specify/` directory contains the shared templates and scripts.

Run the following slash commands one at a time in **Copilot Chat**, not in the terminal. Select an agent that can write files and run the project scripts.

### Set the Constitution

The constitution sets non-negotiable rules for the whole project. Keep these rules general and leave feature-specific requirements for the specification.

```text
/speckit-constitution Follow the project's coding conventions.
Keep user interfaces simple and accessible by keyboard.
Cover changes to user-facing behavior with automated tests.
Document changes to public interfaces.
```

!!! info "Project principles"
	`.specify/memory/constitution.md` records the rules that apply to every feature.

### Create the Specification

A technology-neutral specification explains *what* users need and *why*. Describe how users navigate the list, and leave the choice of frameworks and libraries for the plan.

```text
/speckit-specify Let users browse their full analysis history, newest first.
Show up to 10 analyses per page, the page number, and Previous and Next buttons.
```

The default workflow creates two documents in the feature directory:
	* `spec.md` describes what the feature must do and how to verify it.
	* `checklists/requirements.md` checks whether the specification is clear, complete, and testable.

!!! important "Review and Acceptance Checklist"
	Review both documents before planning. The checklist evaluates the specification, not the working feature.

### Clarify Open Questions

Use `/speckit-clarify` to resolve questions marked `[NEEDS CLARIFICATION]`. For example, should **Next** stay visible but disabled on the last page?

```text
/speckit-clarify
```

!!! info "Updated"
	`spec.md` records your answers and the revised acceptance criteria.

### Plan the Change

The plan describes **how** to implement the specification. Name the frameworks, libraries, and testing tools here. IrisLab's Streamlit dashboard already loads the full analysis history to calculate metrics. For this example, paginate only the displayed entries and leave the API unchanged.

```text
/speckit-plan Track the history page in st.session_state["history_page"].
Use st.button for Previous and Next. Slice the newest-first history in Python
to display one page at a time. Keep the full history for dashboard metrics.
Use Playwright to test page navigation, disabled buttons, and keyboard access.
```

!!! info "Created"
	`plan.md` records the technical decisions, affected files, and **Constitution Check**. `research.md` explains the choices, and `quickstart.md` lists verification steps.

### Check the Requirements

Use a checklist to review the specification, not the application. 

```text
/speckit-checklist Create a UX checklist for pagination and button behavior.
```

!!! info "Created"
	`checklists/ux.md` contains review questions about pagination and button behavior.

### Break the Plan into Tasks

Break the plan into small steps for adding the page controls, displaying the right analyses, and testing the first and last pages.

```text
/speckit-tasks
```

!!! info "Created"
	`tasks.md` lists the implementation and testing steps in the order they should be completed.

### Compare the Specification, Plan, and Tasks

Check for conflicts and missing work before implementation. For example, the plan may require keyboard navigation while the tasks cover only mouse clicks.

```text
/speckit-analyze
```

!!! info "Chat report only"
	The report lists conflicts and missing tasks. This read-only command does not change any files.

### Implement the Feature

Once the task list is complete, Spec Kit offers the following command to implement the feature and its tests:

```text
/speckit-implement
```

!!! info "How IrisLab implements features"
	Instead of using speckit's implement approach, the project uses [custom agents](./section-04.md), project instructions, and skills to implement the feature. Give the Developer agent `spec.md`, `plan.md`, and `tasks.md` and ask it to add pagination, write the Playwright tests, and mark completed tasks in `tasks.md`.

### Verify the Implementation

To compare the code and tests with the specification, plan, and tasks to find any requirements the implementation missed.

```text
/speckit-converge
```

!!! info "Report and optional update"
	The report identifies any remaining gaps. If work is missing, the agent adds it to `tasks.md`.

```text
irislab-compose-project/
├── services/frontend/app.py       # Developer agent: add pagination
├── tests/e2e/                     # Developer agent: test navigation
└── specs/001-history-pagination/
	└── tasks.md                   # Developer agent: mark completed tasks
								   # /speckit-converge: add missing tasks, if any
```

Review any new tasks and run the tests.

## Useful Links

- [GitHub Spec Kit Quickstart](https://github.github.io/spec-kit/quickstart.html)
- [Spec Kit for GitHub Copilot](https://github.github.io/spec-kit/integrations/copilot.html)
