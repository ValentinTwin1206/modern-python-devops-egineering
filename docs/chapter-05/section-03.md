# AI-Assisted Specification-Driven Development

Turn the [reviewed findings and prompt from Section 02](./section-02.md#summarize-the-findings) into tasks you can approve. Keep what users need in the specification and how you intend to deliver it in the plan. That lets you change the design without moving the acceptance criteria.

## Applied Project

Follow the tab for your [assigned issue](./section-02.md#applied-project). Start with a clean IrisLab working tree in the Dev Container and the Copilot setup from [Section 01](./section-01.md#building-blocks).

=== "Task 1"

    In `services/api/src/irislab_api/services/analysis.py`, `_history_item()` reads each picture from GridFS and encodes it as Base64. A client that only lists results pays for those reads too. Preserve the default response for existing clients, including `get_analysis_history()` in `services/frontend/api/client.py`.

=== "Task 2"

    `services/frontend/app.py` opens the same dashboard in two modes. In `dashboard.py`, `render_dashboard()` already shows all rows in **History** but only the newest five under **Recent analyses**. Users want to reach older rows without leaving the dashboard.

### Project Layout

These are example files you generate with [GitHub Spec Kit](https://github.com/github/spec-kit), not files supplied by IrisLab. The feature name, checklist names, and optional planning files depend on your choices.

```text
irislab-compose-project/
├── .github/skills/speckit-*/SKILL.md   # specify init
├── .specify/
│   ├── scripts/                        # specify init
│   ├── templates/                      # specify init
│   ├── memory/constitution.md          # /speckit-constitution
│   └── feature.json                    # /speckit-specify
└── specs/001-history-pagination/
    ├── spec.md                         # /speckit-specify
    ├── checklists/
    │   ├── requirements.md             # /speckit-specify
    │   └── ux.md                       # /speckit-checklist
    ├── plan.md                         # /speckit-plan
    ├── research.md
    ├── data-model.md
    ├── contracts/
    ├── quickstart.md
    └── tasks.md                        # /speckit-tasks
```

## Building Blocks

### Overview

Review the project-wide constitution against `CONTRIBUTING.md`. Keep each feature’s specification, plan, and ordered tasks together under `specs/` so reviewers can trace a test back to a user need. Commit these Markdown files alongside the change. The optional Git extension can create a feature branch such as `001-history-pagination`.

### When to Use Spec Kit?

Use a written specification when several clients share an API or when a small change could affect two views. For a typo or a bug with a clear cause and an existing test, a short description and a focused test usually suffice.

### Tradeoffs

#### Pros

Developers and reviewers agree on edge cases before coding. They can compare designs and plan dependencies, compatibility checks, and release order for independently released clients.

#### Cons

Each document takes time to review and can fall out of sync. Check new requirements against the issue. A plausible filter or default suggested by an agent is not a customer decision.

## Development Workflow

### Configure Spec Kit

From the IrisLab root, run the [Specify CLI](https://github.github.io/spec-kit/installation.html). `--here` adds the Copilot integration to the current project. Review any overwrite prompt before accepting it.

```bash
uvx --from specify-cli specify init --here --integration copilot
```

Check the generated skills, scripts, and templates against the [project layout](#project-layout). In **Copilot Chat**, confirm the skills appear when you type `/speckit`. Run the following commands one at a time with an agent allowed to write the documents and run the reviewed scripts, not the read-only Architect.

### Set the Constitution

Use one constitution for both issues. Check existing principles before updating `.specify/memory/constitution.md`.

```text
/speckit-constitution Follow the project's coding conventions.
Keep user interfaces simple and accessible by keyboard.
Cover changes to user-facing behavior with automated tests.
Document changes to public interfaces.
```

Check that the rules apply beyond this feature. A page size of five belongs in the specification, not the constitution.

### Create the Specification

Attach your checked report and put your reviewed prompt after `/speckit-specify`. Adapt the example to your evidence. Treat page sizes, filters, and sorting options beyond the original request as proposals until the customer confirms them.

=== "Task 1"

    ```text
    /speckit-specify Let users check their five latest results without downloading
    older records or pictures. Let them request one original picture separately.
    Keep existing clients working. Consider configurable page size, browsing
    older results, date sorting, and filters for eye color, number of eyes
    detected, and date range. Example: my ten latest green-eye results.
    ```

=== "Task 2"

    ```text
    /speckit-specify Let users browse Recent analyses in place, newest first.
    Next shows older results. Previous restores the same rows. With 12 analyses,
    show pages of five, five, and two. Prevent navigation past either end.
    Preserve dashboard totals and the full History view.
    ```

Read `spec.md` and `checklists/requirements.md` together. The checklist checks whether the requirements are clear and testable. It cannot tell you whether the application passes.

### Clarify Open Questions

Bring the questions from your report and any `[NEEDS CLARIFICATION]` markers to the customer.

=== "Task 1"

    Which filters are in scope? How does a client recognize the last page? Does the date range include both dates? What size or handling-time target would count as an improvement?

=== "Task 2"

    Should unavailable buttons be hidden or disabled? What should an empty list show? What happens if a new analysis arrives while someone browses older results?

Record the agreed answers with the clarification command:

```text
/speckit-clarify
```

Check the revised criteria in `spec.md`. Leave unresolved decisions visible rather than accepting invented answers.

### Plan the Change

Use only the options approved above. The API example assumes the customer accepted the proposed filters and paging controls.

=== "Task 1"

    ```text
    /speckit-plan Preserve the default v1 list, order, and images. With
    include_image=false, return id, created_at, and result without opening GridFS.
    Scope analyses to the signed-in user's user_id. Apply eye_color, eyes_detected,
    from, to, sort, limit, and cursor before image reads. Use created_at and _id
    together for stable date ordering. Return only the owner's original bytes
    at GET /api/v1/analyses/{id}/image as image/png or image/jpeg, not JSON.
    Test both response modes, ownership, filters, and page boundaries.
    Leave Streamlit unchanged.
    ```

=== "Task 2"

    ```text
    /speckit-plan Keep the API unchanged. In services/frontend/dashboard.py,
    keep the current page in Streamlit session state. Slice only Recent analyses
    for Next and Previous. Keep all rows in History. Pass the full list to
    dashboard_stats(history) and use render_cards() for the summary.
    Test row order, boundaries, and unchanged totals with Playwright.
    ```

Check `plan.md` for affected files and the **Constitution Check**. Compare the choices in `research.md` with your report and the verification steps in `quickstart.md` with your baseline.

### Check the Requirements

Ask for a focused checklist. Open the new file under `checklists/` and resolve gaps in the specification before generating tasks.

=== "Task 1"

    ```text
    /speckit-checklist Check image handling, compatibility, ownership, filters, and pagination.
    ```

=== "Task 2"

    ```text
    /speckit-checklist Check page size, row order, navigation at both ends,
    empty history, dashboard totals, and the full History view.
    ```

### Break the Plan into Tasks

Generate `tasks.md` for the selected feature:

```text
/speckit-tasks
```

Compare dependencies with these examples. Later sections use these IDs as shorthand. Map them to your actual IDs and include tests for every approved option.

=== "Task 1"

    ```markdown
    - [ ] T001 Test v1 compatibility and add owner-scoped image-free history with agreed filters and paging.
    - [ ] T002 Return one original picture and test owner-only access.
    - [ ] T003 Compare response sizes and API handling times with Artillery and Grafana.
    ```

=== "Task 2"

    ```markdown
    - [ ] T001 Reproduce missing inline navigation with the baseline Playwright test.
    - [ ] T002 Add Next and Previous only to Recent analyses.
    - [ ] T003 Test boundaries, row order, unchanged totals, and full History.
    ```

### Check for Consistency

Request a read-only comparison of the specification, plan, and tasks:

```text
/speckit-analyze
```

Review the chat report with the [Architect](./section-02.md#configure-the-architect). Trace each acceptance criterion to a task and a check.

=== "Task 1"

    Require tests for the unchanged default response and owner-only access to records and pictures. The image-free test must fail if the service opens a GridFS stream, even if the JSON omits the image.

=== "Task 2"

    Limit pagination to **Recent analyses**. Require checks for row identities and order, not just counts. Keep the API, full **History** view, and dashboard totals unchanged.

Resolve conflicts and explicitly approve the ordered task IDs before handing them to the [Developer in Section 04](./section-04.md#configure-the-developer).

### Implement the Feature

Spec Kit offers `/speckit-implement` as an alternative. **Skip it for this exercise.** [Implement tasks sequentially](./section-04.md#implement-tasks-sequentially) instead so the same work doesn’t run twice.

### Verify the Implementation

After implementation, [verify the change in Section 05](./section-05.md#verify-the-change). Compare the API routes and tests with the agreed response modes, or compare `dashboard.py` and the browser report with the [manual pagination check](./section-02.md#check-dashboard-pagination).

Optionally run `/speckit-converge` afterward to compare the implementation with the documents. Review any additions to `tasks.md` before approving more work. The report doesn’t replace the tests.

## Useful Links

- [GitHub Spec Kit Quickstart](https://github.github.io/spec-kit/quickstart.html)
- [Spec Kit for GitHub Copilot](https://github.github.io/spec-kit/integrations/copilot.html)
