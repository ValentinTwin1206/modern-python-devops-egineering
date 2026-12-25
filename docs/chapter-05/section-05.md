# Specification-Driven Development

Specification-driven development separates *what users need* from *how the team builds it*. A specification describes the expected behavior and gives the team a way to check the result. The technical plan can change while the requirements stay the same.

## Applied Project

IrisLab uses [GitHub Spec Kit](https://github.com/github/spec-kit) as a framework for **spec-driven development**. Spec Kit ships with the Specify CLI, which adds Markdown templates, scripts, and agent skills to the project. These skills guide coding agents such as GitHub Copilot, Claude Code, and Codex through writing a specification, preparing a technical plan, and breaking the work into tasks.

!!! info "Request Size"
	Look at the [Grafana panel from Chapter 4](../chapter-04/section-02.md#history-response-size). A user asks an agent for their ten latest green-eye results. Today, IrisLab sends every saved picture before the agent can answer. Showing fewer cards in Streamlit does not reduce that transfer.

### Project Layout

The following tree shows the main files for the history feature. The comments identify the command that creates each file or directory.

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
| Specification | Describes what users can do. | List results without downloading pictures. |
| Plan | Explains how to build the feature. | Skip GridFS when `include_image=false`. |
| Tasks | Break the plan into steps. | Test the default response, then add the image-free option. |

### When to Use Spec Kit?

Spec Kit helps when several clients share an API. An agent needs only results, while the dashboard expects pictures. A specification makes both needs explicit before implementation starts.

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
/speckit-specify Let users list their own results without downloading pictures.
Let them request one original picture separately. Keep existing clients working.
Let users choose a page size, browse older results and sort by date.
Support filters for eye color, number of eyes detected and date range.
Example: show my ten latest green-eye results without pictures.
```

The default workflow creates two documents in the feature directory:
	* `spec.md` describes what the feature must do and how to verify it.
	* `checklists/requirements.md` checks whether the specification is clear, complete, and testable.

!!! important "Review and Acceptance Checklist"
	Review both documents before planning. The checklist evaluates the specification, not the working feature.

### Clarify Open Questions

Use `/speckit-clarify` to resolve questions marked `[NEEDS CLARIFICATION]`. How does a client find the next page or recognize the last one? Are both dates inclusive? Agree on these details before planning.

```text
/speckit-clarify
```

!!! info "Updated"
	`spec.md` records your answers and the revised acceptance criteria.

### Plan the Change

The plan describes **how** to implement the specification. Name the frameworks, libraries, and testing tools here. IrisLab's Streamlit dashboard already loads the full analysis history to calculate metrics. For this example, paginate only the displayed entries and leave the API unchanged.

```text
/speckit-plan Keep the default v1 list, order and images unchanged.
For include_image=false, return id, created_at and result without opening GridFS.
Return the owner's original PNG or JPEG as image/png or image/jpeg, not JSON.
Query MongoDB analyses by the signed-in user's user_id. Apply eye_color,
eyes_detected, from, to, sort, limit and cursor before reading any images.
Use created_at and _id together for stable pages. Add API tests for both
response modes, ownership, filters and page boundaries. Leave Streamlit unchanged.
```

!!! info "Created"
	`plan.md` records the technical decisions, affected files, and **Constitution Check**. `research.md` explains the choices, and `quickstart.md` lists verification steps.

### Check the Requirements

Use a checklist to review the specification, not the application. 

```text
/speckit-checklist Check image handling, compatibility, ownership and pagination.
```

!!! info "Created"
	Review the generated checklist in `checklists/`. Its filename depends on the topic.

### Break the Plan into Tasks

Start with the image-free list, then the original image download. Add pagination and filters once both response modes work.

```text
/speckit-tasks
```

!!! info "Created"
	`tasks.md` lists the implementation and testing steps in the order they should be completed.

### Check for Consistency

Check for missing work. For example, a test that checks only the JSON cannot tell you whether the service still read the pictures from GridFS.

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
	For this exercise, skip `/speckit-implement`. In the [next section](./section-06.md#custom-agents), give the Developer `spec.md`, `plan.md`, and `tasks.md`. Approve one task at a time, starting with the image-free history and its API tests.

### Verify the Implementation

After implementation, compare the code and tests with the specification, plan and tasks.

```text
/speckit-converge
```

!!! info "Report and optional update"
	The report identifies any remaining gaps. If work is missing, the agent adds it to `tasks.md`.

```text
irislab-compose-project/
├── services/api/src/irislab_api/  # Developer: history and image routes
├── services/api/tests/            # Developer: compatibility and pagination tests
└── specs/001-history-pagination/
	└── tasks.md                   # Developer agent: mark completed tasks
								   # /speckit-converge: add missing tasks, if any
```

Review any new tasks and run the tests.

## Useful Links

- [GitHub Spec Kit Quickstart](https://github.github.io/spec-kit/quickstart.html)
- [Spec Kit for GitHub Copilot](https://github.github.io/spec-kit/integrations/copilot.html)
