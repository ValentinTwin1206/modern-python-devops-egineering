# Specification-Driven Development

Specification-driven development separates **what users need** from **how the team builds it**. A specification describes the expected behavior and gives the team a way to check the result. The technical plan can change while the requirements stay the same.

## Applied Project

The example project is a task list that currently shows every task on one page. This section uses [GitHub Spec Kit](https://github.com/github/spec-kit) to specify, plan, and implement **pagination**. Users see up to 10 tasks per page and move through the list with **Previous** and **Next**.

### Project Layout

The following tree shows the main files after planning. The comments identify the command that creates or updates each file. The feature directory name is an example.

```text
task-list/
├── .github/skills/
│   └── speckit-*/SKILL.md         # specify init
├── .specify/
│   ├── scripts/                   # specify init
│   ├── templates/                 # specify init
│   ├── memory/
│   │   └── constitution.md        # /speckit-constitution
│   └── feature.json               # /speckit-specify
└── specs/001-task-pagination/
	├── spec.md                    # /speckit-specify, /speckit-clarify
	├── checklists/
	│   ├── requirements.md        # /speckit-specify, /speckit-clarify
	│   └── ux.md                  # /speckit-checklist
	├── plan.md                    # /speckit-plan
	├── research.md                # /speckit-plan
	├── quickstart.md              # /speckit-plan
	└── tasks.md                   # /speckit-tasks
```

The constitution applies to the whole project. Each new feature gets its own directory under `specs/`. The plan may also include `data-model.md` or `contracts/` if the feature changes stored data or an interface.

## Building Blocks

### Overview

Spec Kit provides templates, scripts, and skills that guide a coding agent from a feature description to working code. It stores the specification, plan, and tasks as Markdown files in the repository.

| Building Block | Role | Task List Example |
|----------------|------|-----------------|
| Project constitution | Sets rules for every feature. | Test changes to user-facing behavior. |
| Specification | Describes what users can do. | Select **Next** to see the next 10 tasks. |
| Plan | Explains how to build the feature. | Store the current page in React state. |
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

### Initialize Spec Kit

Initialize Spec Kit in the existing project so GitHub Copilot can use its skills. Start with a clean working tree and run the [Specify CLI](https://github.github.io/spec-kit/installation.html) from the project root. The `--here` option uses the current directory.

```bash
uvx --from specify-cli specify init --here --integration copilot
```

!!! info "Created"
	`.github/skills/speckit-*/SKILL.md` files tell Copilot how to run each command. The `.specify/` directory contains the shared templates and scripts.

Run the following slash commands one at a time in **Copilot Chat**, not in the terminal. Select an agent that can write files and run the project scripts.

### Set the Project Rules

Use the project constitution to define rules that every feature must follow. If the project already has one, review it before adding rules.

```text
/speckit-constitution Make all controls accessible by keyboard.
Cover changes to user-facing behavior with automated tests.
```

!!! info "Created or updated"
	`.specify/memory/constitution.md` records the rules that apply to every feature.

### Describe the Expected Behavior

Keep the specification **technology-neutral**. Describe **what** users need and **why**. The page size and button behavior belong here. Frameworks, libraries, and implementation details belong in the plan.

```text
/speckit-specify Help users browse long task lists without scrolling
through every task. Show up to 10 tasks per page in their existing order.
Start on page 1, show the current page number, and let users move
between pages with Previous and Next.
```

!!! info "Created"
	`spec.md` describes the expected behavior and acceptance criteria. `checklists/requirements.md` lists checks for the quality of the specification.

### Clarify Open Questions

Ask the agent to find unclear requirements, including items marked `[NEEDS CLARIFICATION]`. For this example, keep both buttons visible and disable **Previous** on the first page and **Next** on the last. Express the decision as a testable **acceptance criterion**:

> Given 23 tasks, when the user selects **Next** twice from page 1, page 3 shows tasks 21–23. **Next** is disabled and **Previous** is available.

```text
/speckit-clarify
```

!!! info "Updated"
	`spec.md` records your answers and the revised acceptance criteria.

### Plan the Change

The plan describes **how** to implement the specification. Name the required frameworks, libraries, and testing tools here. For this example, the application already uses React and Playwright. A different frontend framework would change the plan, not the acceptance criteria.

```text
/speckit-plan Use React's useState to track the current page.
Use tasks.slice(start, end) to display only the tasks on the current page.
Use Playwright to test page navigation, disabled buttons, and keyboard access.
```

!!! info "Created"
	`plan.md` records the technical decisions, affected files, and **Constitution Check**. `research.md` explains the choices, and `quickstart.md` lists verification steps.

### Check the Requirements

Use a checklist to review the specification, not the application. For example, does it say which buttons are disabled when all tasks fit on one page?

```text
/speckit-checklist Create a UX checklist for pagination and button behavior.
```

!!! info "Created"
	`checklists/ux.md` contains review questions about pagination and button behavior.

### Break the Plan into Tasks

Break the plan into small steps for adding the page controls, displaying the right tasks, and testing the first and last pages.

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

Resolve any gaps in the task list, then ask the agent to implement pagination and add the planned tests.

```text
/speckit-implement
```

!!! info "Updated"
	`src/` contains the pagination code, `tests/` contains the new tests, and `tasks.md` marks completed tasks.

### Verify the Implementation

Compare the code and tests with the specification, plan, and tasks to find any requirements the implementation missed.

```text
/speckit-converge
```

!!! info "Report and optional update"
	The report identifies any remaining gaps. If work is missing, the agent adds it to `tasks.md`.

```text
task-list/
├── src/                           # /speckit-implement: add pagination
├── tests/                         # /speckit-implement: test navigation
└── specs/001-task-pagination/
	└── tasks.md                   # /speckit-implement: mark completed tasks
								   # /speckit-converge: add missing tasks, if any
```

Review any new tasks and run the tests. Then try the 23-task example yourself. Check that page 3 shows only the last three tasks and that **Previous** takes you back to tasks 11–20.

## Useful Links

- [GitHub Spec Kit Quickstart](https://github.github.io/spec-kit/quickstart.html)
- [Spec Kit for GitHub Copilot](https://github.github.io/spec-kit/integrations/copilot.html)
