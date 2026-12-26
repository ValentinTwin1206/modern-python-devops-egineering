# Maintain the course with OpenCode

Start OpenCode at the repository root. Restart it after adding or changing
skills or commands. Use Python 3.12+, `uv` and an authenticated GitHub CLI.
For reader tests, also install local Docker with Compose v2 and the
[Dev Container CLI](https://github.com/devcontainers/cli) (`devcontainer`).

## Skills

Skills tell OpenCode how to handle a task. OpenCode loads the relevant
instructions when you enter a prompt or use a custom command.

### `irislab-planner`

The planner turns a topic or draft into `plans/plan-chapter-NN.md`. It checks
the course and IrisLab source for prerequisites, gaps and overlap. Each plan
records the section order, shared headings, source evidence, exercises and
expected results. Commit plans with the course so others can review them.
MkDocs publishes only the course pages. For existing chapters, the planner
records structural changes separately in `plans/refactor-chapter-NN.md`.

Prefer a short explanation of the building blocks and how they fit together,
followed by guided practice with a visible result. Adapt the order to the topic.
For CI/CD, it may be clearer to explain, inspect and verify one pipeline stage
at a time. The plan explains why an alternative fits.

### `irislab-writer`

The writer creates or restructures chapters from approved plans, adds sections and updates
existing pages. It keeps explanations concise, matches the chapter layout
and checks code against IrisLab. It also handles review and static verification.

Ask OpenCode to compare headings without editing the chapter.

```text
Use irislab-writer to compare the sections in chapter-04 and suggest a shared heading structure.
```

### `irislab-validator`

The validator runs reader steps in a fresh local IrisLab Dev Container. It keeps
temporary scripts in `.work/` and reports results and blockers in a short chat
table. The stack needs its configured ports and subnet available.

Start a read-only test of the Python virtual environment instructions.

```text
/docs-test chapter-01/section-02.md
```

### Shared IrisLab source

All three skills follow [the source selection rules](.opencode/references/irislab-source.md).
The helper uses `gh api` to select the branch in
`ValentinTwin1206/irislab-compose-project` that matches your documentation
branch. It uses `main` if no match exists or you have a detached HEAD.
GitHub errors stop the comparison. Each task uses one fixed commit, including
any corrections and retests. Plans record the branch and commit for later use.

## Custom Commands

Enter these commands in OpenCode. Use paths relative to `docs/` for course
pages. After editing pages or navigation, OpenCode runs a strict MkDocs build
and recommends a reader check. Only an explicit
`/docs-test` or `/docs-fix` runs reader steps. You can skip both.

**New chapter**

Review the saved plan and approve it before creating the chapter. You can
resume in another OpenCode session.

```mermaid
flowchart LR
    A["/docs-outline"] --> P["plans/plan-chapter-NN.md"]
    P -->|Revise| A
    P -->|Approve| B["/docs-chapter"]
    B --> C["/docs-review"] --> D["/docs-verify"]
    D --> E{Run reader steps?}
    E -->|Check| F["/docs-test"]
    E -->|Correct and retest| G["/docs-fix"]
    E -->|Skip| H[Done]
```

**Existing chapter**

Add a section or update existing pages without a plan, then review the changes.

```mermaid
flowchart LR
    A{What changes?} -->|New section| B["/docs-section"]
    A -->|Existing pages| C["/docs-update"]
    A -->|Chapter structure| P["/docs-refactor"]
    P -->|Review and approve| R["/docs-refactor --apply"]
    R --> D
    B --> D["/docs-review"]
    C --> D
    D --> E["/docs-verify"] --> F{Run reader steps?}
    F -->|Check| G["/docs-test"]
    F -->|Correct and retest| H["/docs-fix"]
    F -->|Skip| I[Done]
```

### `/docs-outline`

Provide a topic, draft or file. Specify a chapter number or let the planner
choose the next unused number. This example creates `plans/plan-chapter-05.md`
with status `Draft`.

```text
/docs-outline chapter-05 CI pipelines for IrisLab. Cover linting, tests and image builds.
```

Review the file and request changes by chapter number. Substantive revisions
return the plan to `Draft`.

```text
/docs-outline chapter-05 Split testing and image builds into separate sections.
```

To save approval for a later session, explicitly approve the current plan.

```text
/docs-outline chapter-05 I approve the current plan.
```

### `/docs-chapter`

Use the saved `Approved` plan to create the overview, section pages and navigation.

```text
/docs-chapter chapter-05
```

You can also approve and write in one request:

```text
/docs-chapter chapter-05 I approve the current plan.
```

If IrisLab has changed since planning, the writer checks the exercises against
the new revision. Material differences require a revised plan and renewed
approval. The writer marks the plan `Implemented` after the pages, navigation
and strict build pass their checks.

### `/docs-refactor`

Plan a whole-chapter restructure. The planner reads every page and maps current
topics to their proposed destinations. It explains what to keep, move, merge,
split, add or remove and identifies links that would need updating.

```text
/docs-refactor chapter-04 Organize the chapter around the CI/CD pipeline stages.
```

Review `plans/refactor-chapter-04.md`. Run the command again with feedback
to revise the draft. Without `--apply`, only the plan changes.

```text
/docs-refactor chapter-04 I approve the current refactor plan.
```

Apply the saved approval in the same or a later session. The flag alone does
not approve a draft. The writer checks the plan against the current chapter
and IrisLab revision, updates pages, links and navigation, then runs the strict
build. Material changes require a revised plan and renewed approval.

```text
/docs-refactor chapter-04 --apply
```

### `/docs-section`

Add a section that follows the chapter's heading structure and update
the overview and navigation.

```text
/docs-section chapter-04 Pipeline triggers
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

Follow the documented instructions in order and check the expected results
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
