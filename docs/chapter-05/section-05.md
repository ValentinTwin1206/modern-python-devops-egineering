# AI-Assisted Code Review

## Applied Project

Review the pull request for your [assigned issue](./section-03.md#applied-project). Use the [test results and measurements from Section 04](./section-04.md#verify-the-change) to check each task against the specification.

## Building Blocks

### Open Code Review

[Alibaba’s Open Code Review](https://github.com/alibaba/open-code-review) is a command-line tool called `ocr`. It combines a fixed process for selecting and checking Git changes with an AI agent that reads surrounding code. It returns comments tied to specific files and lines.

For example, `ocr` might flag a GridFS read that still happens before the API checks `include_image`. The response could look correct while the server still loads every picture. A test that fails on a file read can confirm or dismiss that finding.

### Independent Human Review

For dashboard pagination, a test might count five cards on each of the first two pages without noticing a repeated result. Check the card IDs or other distinguishing details, not just the count. A review with no comments does not prove that the feature works.

## Development Workflow

### Configure the Tool

With Node.js and npm installed, run these commands in the VS Code terminal:

```bash
npm install -g @alibaba-group/open-code-review
ocr config provider
ocr config model
```

Choose a [provider](https://open-codereview.ai/docs/configuration) approved for your source code, follow its authentication prompts, then select a model available to that account. Keep credentials out of the repository. The CLI runs locally, but the provider can receive code beyond the diff.

### Review Changes Independently

Start a **new chat** with the [Reviewer](./section-03.md#custom-agents) so it does not inherit the Developer’s reasoning. Share the pull request diff and the path to the feature directory containing `spec.md` and `plan.md`. Ask for findings in chat, not edits.

=== "Task 1"

	```text
	Does the image-free path skip GridFS entirely? Can users see only their own
	records and pictures? Check that the default response is unchanged.
	Cite the file and line for any mismatch.
	```

=== "Task 2"

	```text
	Can users reach every result exactly once when paging forward? Does
	Previous restore the same cards? Check keyboard access, page boundaries,
	and dashboard totals. Cite the file and line for any mismatch.
	```

### Review the Branch

From the IrisLab repository root, check out the feature branch and commit the changes you want reviewed. If the pull request targets `main`, run:

```bash
git fetch origin
ocr review --from origin/main --to HEAD
```

Open each cited line and check the surrounding function. For a confirmed issue, add a regression test, fix the code and rerun the test. Record why you dismissed any finding that would otherwise block approval.

### Confirm Customer Acceptance

In the pull request, link each acceptance criterion to its evidence. After review, summarize the results in the issue and ask the customer to confirm the change.

=== "Task 1"

	- **T001:** Show that the default response still includes pictures and the image-free response returns the same results in the same order without reading GridFS.
	- **T002:** Link the tests for the original file’s bytes, content type, and owner-only access.
	- **T003:** Share the Artillery reports and Grafana charts. Report changes in response size and API handling time separately.

	Ask the customer to refresh the list with `include_image=false`, compare the wait and data usage, and open one original picture.

=== "Task 2"

	- **T001:** Link the original Playwright report showing where navigation stopped.
	- **T002:** Show that **Next** displays all 12 results in groups of five, five, and two without gaps or duplicates. **Previous** should restore the same cards.
	- **T003:** Link the checks for empty, single-page, and multipage histories. Confirm that navigation stops at both ends and the totals stay unchanged.

	Ask the customer to find an analysis from an earlier shift and return to the newest results.