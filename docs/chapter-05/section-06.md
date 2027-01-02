# AI-Assisted Code Review

Review the feature branch independently before asking the customer to accept it. Bring the pull request diff, the [approved tasks](./section-03.md#break-the-plan-into-tasks), and the [test results and measurements from Section 05](./section-05.md#verify-the-change).

## Applied Project

Compare the change with your [assigned issue](./section-02.md#applied-project), not just the Developer’s summary.

=== "Task 1"

    Check compatibility and ownership. A response can omit pictures even if `_history_item()` still reads and encodes each one. Look for a test that fails on a GridFS read.

=== "Task 2"

    Check navigation in **Recent analyses**. The dashboard already showed five rows, and **History** already showed all results. Counting five rows on two pages won’t reveal a repeated result. Compare their identities and order.

## Building Blocks

### Open Code Review

[Alibaba’s Open Code Review](https://github.com/alibaba/open-code-review) supplies the `ocr` CLI. It reviews a Git diff and surrounding code and reports findings by file and line. It’s separate from the OpenCode client you configured in Section 01.

### Independent Human Review

Check each finding against the code and tests. A review without comments doesn’t prove the feature works. Follow `CONTRIBUTING.md`: the pull request needs a valid title, a green `ci-ok` check, and a review. An agent’s report doesn’t replace human approval.

## Development Workflow

### Configure the Reviewer

In the IrisLab workspace, create `.github/agents/reviewer.agent.md` if it doesn’t exist. This course example isn’t supplied by IrisLab. If you already have a Reviewer, compare its permissions before using it.

```markdown title=".github/agents/reviewer.agent.md"
---
name: Reviewer
description: Compare an IrisLab change with its acceptance criteria.
tools: [read, search]
---
Review the supplied diff without editing files.
For each issue, cite the file and line, explain the impact,
and suggest a fix. State what you could not verify.
```

In VS Code Chat, select **Reviewer** and check that only read and search tools are available. Supply the diff and test output yourself. The role can’t run Git or tests.

### Configure the Tool

In the Dev Container’s VS Code terminal, use npm to install Alibaba’s CLI:

```bash
npm install -g @alibaba-group/open-code-review
```

Choose a [provider](https://open-codereview.ai/docs/configuration) approved for your source code and follow its authentication prompts. Keep credentials out of the repository. The CLI runs locally, but the provider can receive code beyond the diff.

```bash
ocr config provider
```

Select a model available to that account:

```bash
ocr config model
```

### Review Changes Independently

Start a **new chat** with the [Reviewer](#configure-the-reviewer) so it doesn’t inherit the Developer’s reasoning. Attach the pull request diff, original issue, and sanitized test reports. Point to the feature directory containing `spec.md`, `plan.md`, and `tasks.md`. Ask for findings in chat, not edits.

=== "Task 1"

    Ask the Reviewer to trace both response modes and the image endpoint:

    ```text
    Does the image-free path skip GridFS entirely? Can users see only their own
    records and pictures? Check that the default response is unchanged.
    Cite the file and line for any mismatch. Identify missing test coverage.
    ```

=== "Task 2"

    Ask the Reviewer to follow both calls to render_dashboard() from `app.py`:

    ```text
    Can users reach every result exactly once when paging forward in Recent
    analyses? Does Previous restore the same rows? Check keyboard access and
    page boundaries. Does dashboard_stats(history) use the full list for the
    totals shown by render_cards()? Is History still complete? Cite the file
    and line for any mismatch. Identify missing test coverage.
    ```

### Review the Branch

From the IrisLab root, check out the feature branch and commit the changes you want reviewed. The following comparison excludes uncommitted work. Fetch the latest target branch:

```bash
git fetch origin
```

If the pull request targets `main`, compare it with the committed feature branch. Otherwise substitute the actual remote target for `origin/main`:

```bash
ocr review --from origin/main --to HEAD
```

Compare the reviewed files with the pull request diff. Open each cited line from both reviews and check the surrounding function and test evidence. For a confirmed defect, add a failing regression test, fix the code, and rerun the test. Review the updated diff. Record why you dismissed any finding, which files or criteria went unchecked, and what still blocks approval.

### Confirm Customer Acceptance

Link each acceptance criterion to its evidence in the pull request. Use your actual task IDs and report any omissions or unresolved questions in the original issue.

=== "Task 1"

    - **T001:** Show that the default response still includes pictures and image-free history returns the same owner’s results in the same order without reading GridFS.
    - **T002:** Link the tests for the original file’s bytes, content type, and owner-only access.
    - **T003:** Share the Artillery reports and Grafana charts for the labeled intervals. Report changes in response size and API handling time separately.

    Ask the customer to refresh the list with `include_image=false`, compare the wait and data usage, and open one original picture.

=== "Task 2"

    - **T001:** Link the original Playwright failure at the missing dashboard controls.
    - **T002:** Show the 12 results in groups of five, five, and two without gaps or duplicates. **Previous** must restore the same rows.
    - **T003:** Link checks for empty, single-page, and multipage histories. Confirm both navigation limits, unchanged totals, and all 12 rows together in **History**.

    Ask the customer to find an analysis from an earlier shift without leaving the dashboard, then return to the newest results.

Ask the customer to confirm the original request is met. Record their response in the issue. Keep unmet criteria open rather than treating a passing test as acceptance.