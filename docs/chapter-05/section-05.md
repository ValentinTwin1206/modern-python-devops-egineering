# AI-Assisted Code Review

## Applied Project

Bob opens a pull request for image-free history. Before Alice approves it, she wants evidence that the new option reduces traffic and that existing clients still receive pictures by default.

## Building Blocks

### Open Code Review

[Alibaba’s Open Code Review](https://github.com/alibaba/open-code-review) is a command-line tool called `ocr`. It combines a fixed process for selecting and checking Git changes with an AI agent that reads surrounding code. It returns comments tied to specific files and lines.

For example, `ocr` might flag a GridFS read that still happens before the API checks `include_image`. The response could look correct while the server still loads every picture. A test that fails on a file read can confirm or dismiss that finding.

### Independent Human Review

The tool reviews code. The team checks the change against the specification, [test results and measurements](./section-07.md). A review with no comments is not proof that the customer’s requirements are met.

## Development Workflow

### Configure the Tool

With Node.js and npm installed, run these commands in the VS Code terminal:

```bash
npm install -g @alibaba-group/open-code-review
ocr config provider
ocr config model
```

Choose a [provider](https://open-codereview.ai/docs/configuration) approved for your source code, follow its authentication prompts, then select a model available to that account. Keep credentials out of the repository. The CLI runs locally, but the provider can receive code beyond the diff.

### Review the Branch

From the IrisLab repository root, check out the feature branch and commit the changes you want reviewed. If the pull request targets `main`, run:

```bash
git fetch origin
ocr review --from origin/main --to HEAD
```

Open each cited line and check the surrounding function. For a confirmed issue, add a regression test, fix the code and rerun the test. Record why you dismissed any finding that would otherwise block approval.

### Confirm Customer Acceptance

In the pull request, link each acceptance criterion to its evidence: the default-response test, the image-free test and the measured bytes per response. Ask Alice to review the evidence before posting a summary to the issue. Ask the customer to refresh their latest results with `include_image=false` and confirm whether the wait and data usage improved.