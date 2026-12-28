# Contributing

Choose **[OpenCode](#set-up-opencode)** or **[GitHub Copilot in VS Code](#set-up-github-copilot-in-vs-code)**.
You only need one. Both use the same commands to plan, edit and check the course.

## Prerequisites

Install [Git](https://git-scm.com/downloads), [Python 3.12 or later](https://www.python.org/downloads/),
[uv](https://docs.astral.sh/uv/getting-started/installation/) and the [GitHub CLI](https://cli.github.com/).
Clone this repository and open a terminal in the folder that contains `AGENTS.md`.

Sign in to GitHub so the agent can read the IrisLab source code:

```bash
gh auth login
```

Install the documentation tools, including MkDocs, from the lockfile:

```bash
uv sync --frozen
```

You only need Docker for [reader tests](#testing-and-validation).

## Set Up OpenCode

1. [Install OpenCode](https://opencode.ai/docs/). Run `opencode` in the repository root.
2. Enter `/connect` to sign in to your AI provider if needed. Use `/models` to select a model.
3. Type `/docs-` to find the project commands. Select `/docs-review` and try the example below.

## Set Up GitHub Copilot in VS Code

1. [Install VS Code](https://code.visualstudio.com/download). Use **File → Open Folder** to open the repository root, not just `docs/`.
2. [Set up GitHub Copilot](https://code.visualstudio.com/docs/copilot/setup) and sign in with a GitHub account that has Copilot access.
3. Open **Chat** and type `/docs-` to see the project prompts. Select `/docs-review` and add the page path shown below.

## Run Your First Review

Enter this in **chat**, not in the terminal. Use paths relative to `docs/`.

```text
/docs-review chapter-04/section-02.md
```

The agent checks one page and reports any issues in chat. It does not edit files or run the exercises.

## How the Commands Work

OpenCode reads `.opencode/commands/`. VS Code reads `.github/prompts/`.
Both follow [AGENTS.md](AGENTS.md) and use the same **skills**: instructions for specific tasks.
You do not need to install the skills separately.

| Skill | What it does |
| --- | --- |
| [irislab-planner](.agents/skills/irislab-planner/SKILL.md) | Creates and revises chapter plans. |
| [irislab-writer](.agents/skills/irislab-writer/SKILL.md) | Writes, reviews and checks course pages. |
| [irislab-validator](.agents/skills/irislab-validator/SKILL.md) | Runs the steps a reader would follow in a fresh Dev Container. |

Each task uses one fixed version of IrisLab, including corrections and retests.
The agent looks for a branch with the same name as your documentation branch.
If there is no match, it uses `main`. See the [source selection rules](.agents/references/irislab-source.md).

## Command Reference

| To do this | Use this command in chat |
| --- | --- |
| Draft or revise a chapter plan | `/docs-outline chapter-06 Deploy IrisLab` |
| Write an approved chapter | `/docs-chapter chapter-06` |
| Plan a change to a chapter’s structure | `/docs-refactor chapter-04 Group sections by pipeline stage` |
| Add a section | `/docs-section chapter-04 Pipeline triggers` |
| Match code and explanations to IrisLab | `/docs-update chapter-04/section-02.md` |
| Review without editing | `/docs-review chapter-04` |
| Check sources, links, navigation and the build | `/docs-verify chapter-04` |
| Run reader steps without editing | `/docs-test chapter-04/section-02.md` |
| Fix confirmed documentation errors and retest | `/docs-fix chapter-04/section-02.md` |

To compare against a local IrisLab checkout, append `--local ../irislab-compose-project`
to `/docs-update`. Only committed changes are included.

## Development Workflows

### Create a Chapter

1. Run `/docs-outline chapter-06 Deploy IrisLab` and read `plans/plan-chapter-06.md`.
2. To request changes, run `/docs-outline chapter-06` with your feedback.
3. When the plan is ready, enter `/docs-outline chapter-06 I approve the current plan.`
4. Run `/docs-chapter chapter-06` to create the pages and update the navigation.

Commit the plan with the chapter. If the plan changes substantially, review and approve it again.

```mermaid
flowchart LR
    A["/docs-outline"] --> P{Review plan}
    P -->|Revise| A
    P -->|Approve| B["/docs-chapter"]
    B --> C["/docs-review"] --> D["/docs-verify"]
```

### Update an Existing Chapter

Use `/docs-section` or `/docs-update` for routine changes. Neither requires a plan.
To reorganize a whole chapter, first create a plan:

1. Run `/docs-refactor chapter-04 Group sections by pipeline stage`.
2. Review `plans/refactor-chapter-04.md`. Request changes or enter `/docs-refactor chapter-04 I approve the current refactor plan.`
3. Run `/docs-refactor chapter-04 --apply`. The flag applies an approved plan. It does not approve a draft.

```mermaid
flowchart LR
    A{What changes?} -->|New section| B["/docs-section"]
    A -->|Existing pages| C["/docs-update"]
    A -->|Chapter structure| P["/docs-refactor"]
    P -->|Review and approve| R["/docs-refactor --apply"]
    R --> D
    B --> D["/docs-review"]
    C --> D
    D --> E["/docs-verify"]
```

## Testing and Validation

After editing course pages or navigation, the agent runs a strict MkDocs build.
This checks the site, **not the exercises**. To run just the build in a terminal:

```bash
uv run --frozen mkdocs build --strict
```

Reader tests are optional. They require local [Docker with Compose v2](https://docs.docker.com/compose/install/)
and the [Dev Container CLI](https://github.com/devcontainers/cli). The agent runs
the exercises only in a fresh IrisLab Dev Container, never on your host.

- **Changed only the wording?** Skip reader tests.
- **Changed the steps?** Use `/docs-test` to check them without editing the page.
- **Suspect an error?** Use `/docs-fix` to reproduce it, correct the documentation and retest in a fresh container.

## Troubleshooting

| Problem | What to check |
| --- | --- |
| Commands or skills are missing | Open the repository root. Start a new Copilot chat or restart OpenCode, then type `/docs-`. |
| The agent cannot read IrisLab | Run `gh auth status` in the same terminal environment and check access to `ValentinTwin1206/irislab-compose-project`. |
| The Dev Container fails to start | Check that Docker is running and that `docker compose version` and `devcontainer --version` work. Check for port or subnet conflicts. |
