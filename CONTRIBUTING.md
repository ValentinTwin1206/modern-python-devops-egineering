# Maintain the course with OpenCode

Start OpenCode at the repository root. Restart it after adding or changing
skills or commands. Use Python 3.12+, `uv` and an authenticated GitHub CLI.
For reader tests, also install local Docker with Compose v2 and the
[Dev Container CLI](https://github.com/devcontainers/cli) (`devcontainer`).

## Skills

Skills tell OpenCode how to handle a task. OpenCode loads the relevant
instructions when you enter a prompt or use a custom command.

### `irislab-docs`

This skill keeps the writing concise, matches the chapter layout and checks
code against IrisLab. It uses `gh api` to select the branch in
`ValentinTwin1206/irislab-compose-project` that matches your documentation
branch. It uses `main` if no match exists or you have a detached HEAD.
GitHub errors stop the comparison. Each task uses one fixed commit.

Ask OpenCode to compare headings without editing the chapter.

```text
Use irislab-docs to compare the sections in chapter-04 and suggest a shared heading structure.
```

### `irislab-workflow`

This skill runs reader steps in a fresh local IrisLab Dev Container. It keeps
temporary scripts in `.work/` and reports results and blockers in a short chat
table. The stack needs its configured ports and subnet available.

Start a read-only test of the Python virtual environment instructions.

```text
/docs-test chapter-01/section-02.md
```

## Custom Commands

Enter these commands in OpenCode. Use paths relative to `docs/`. After an
edit, OpenCode recommends a check and asks whether to proceed. Only an explicit
`/docs-test` or `/docs-fix` runs reader steps. You can skip both.

**New chapter**

Evaluate the outline and approve it before creating the chapter.

```mermaid
flowchart LR
    A["/docs-outline"] -->|Approve| B["/docs-chapter"]
    B --> C["/docs-review"] --> D["/docs-verify"]
    D --> E{Run reader steps?}
    E -->|Check| F["/docs-test"]
    E -->|Correct and retest| G["/docs-fix"]
    E -->|Skip| H[Done]
```

**Existing chapter**

Choose whether to add a section or update existing pages, then review the changes.

```mermaid
flowchart LR
    A{What changes?} -->|New section| B["/docs-section"]
    A -->|Existing pages| C["/docs-update"]
    B --> D["/docs-review"]
    C --> D
    D --> E["/docs-verify"] --> F{Run reader steps?}
    F -->|Check| G["/docs-test"]
    F -->|Correct and retest| H["/docs-fix"]
    F -->|Skip| I[Done]
```

### `/docs-outline`

Provide a topic or paste a draft. OpenCode checks for gaps and overlap, then
proposes learning goals, section order and shared headings without editing files.

```text
/docs-outline Plan a chapter on CI pipelines for IrisLab. Cover linting, tests and image builds.
```

### `/docs-chapter`

Once you approve the outline, create the overview, section pages and navigation
in the same conversation.

```text
/docs-chapter Use the approved CI pipeline outline.
```

### `/docs-section`

Add a Grafana section that follows the chapter's heading structure and update
the overview and navigation.

```text
/docs-section chapter-04 Grafana dashboards
```

### `/docs-update`

Synchronize complete code blocks and their explanations with IrisLab. Append
`--local ../irislab-compose-project` to use committed local branches instead
of GitHub. Uncommitted changes are excluded.

```text
/docs-update chapter-04/section-02.md
```

### `/docs-review`

Find unclear explanations, inconsistent headings and technical errors without
editing the pages.

```text
/docs-review chapter-04
```

### `/docs-verify`

Compare the chapter with IrisLab, check links and navigation, and run a strict
MkDocs build.

```text
/docs-verify chapter-04
```

### `/docs-test`

Follow the monitoring instructions in order and check the expected results
without changing the documentation.

```text
/docs-test chapter-04/section-02.md
```

### `/docs-fix`

Reproduce a failure, correct verified documentation errors and rerun the steps
in a fresh container. OpenCode reports environment or IrisLab issues separately.

```text
/docs-fix chapter-04/section-02.md
```
