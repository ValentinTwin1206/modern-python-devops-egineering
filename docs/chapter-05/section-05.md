# AI-Assisted Code Review

## Applied Project

### Project Setup 

In [Section 02](./section-02.md), you created a specification, a technical plan and an ordered task list. In [Section 03](./section-03.md), the **Developer** implemented those tasks with the help of custom agents and skills. Now you will check the resulting changes independently.

You will use [Alibaba Open Code Review](https://github.com/alibaba/open-code-review) (OCR) for the AI-assisted review and a human review to decide what happens to each finding.

Before starting the review, make sure the implementation is ready to inspect.

1. Open the IrisLab repository in VS Code.
2. Check that the Developer has completed the task you want to review.
3. Run the relevant tests and keep their output.
4. Check that `spec.md`, `plan.md` and `tasks.md` are available in the feature directory.
5. Check the Git status. Do not include unrelated changes in the review.

Use a focused feature branch. If the pull request targets `main`, fetch the latest remote references:

```bash
git fetch origin
git status
```

!!! warning "Review the intended changes"
    OCR reviews the Git changes selected by the command. In workspace mode this includes staged, unstaged and non-ignored untracked changes. For a branch review, use an explicit base and target so unrelated local changes are not included.


### The Review Loop

Code review is an iterative process. The reviewer checks the implementation, evaluates the findings and decides whether changes are needed. Confirmed issues are passed back to the Developer for correction. After each change, the tests and review are repeated to check that the issue is resolved and no new problems have been introduced.

The loop continues until all relevant findings have been addressed and the implementation meets the specification.

```mermaid
flowchart TD
    A[Developer completes a task] --> B[Run tests]
    B --> C[AI code review]
    C --> D[Human checks each finding]
    D --> E{Finding confirmed?}
    E -->|Yes| F[Hand finding to Developer]
    F --> G[Add or update regression test]
    G --> H[Fix the code]
    H --> B
    E -->|No| I[Record reason and dismiss]
    I --> J{All findings handled?}
    J -->|No| D
    J -->|Yes| K[Final human review]
    K --> L[Check acceptance criteria and evidence]
    L --> M[Prepare pull request for approval]
```

The loop ends when the relevant tests pass, all material findings have been handled, and the final changes still meet the specification. A clean AI report alone is not enough.

## Building Blocks

### Alibaba Open Code Review

[Alibaba Open Code Review](https://github.com/alibaba/open-code-review) is an open-source command-line tool written in GoLang. Its command is `ocr`. It reviews Git changes and can also scan complete files with `ocr scan`.

OCR is designed to combine two approaches:

- **Deterministic engineering** handles steps that should be predictable, such as selecting files, grouping related files and matching review rules.
- **An AI agent** analyses the code, retrieves surrounding context and explains possible defects.

This combination helps avoid a common problem with general-purpose coding agents: they may review only part of a large change or report a finding against the wrong line.

### The Hybrid Approach

A language model is useful when a review needs context and judgement. It can follow a call through several files, reason about a possible bug and explain its impact. But a prompt alone cannot guarantee that every changed file is reviewed or that a comment points to the correct line.

OCR therefore keeps important review steps outside the language model.

| Deterministic engineering | AI agent |
|---|---|
| Selects the changed files to review. | Understands what the code is trying to do. |
| Filters files that should not be reviewed. | Reads surrounding code and follows relevant calls. |
| Groups related files into review units. | Reasons about bugs, security and behaviour. |
| Matches review rules to files. | Applies the rules to the actual implementation. |
| Helps position and check review comments. | Explains the finding and its possible impact. |

The deterministic part does not decide every code-quality question. It makes the review process more controlled. The agent handles the parts that need interpretation.

OCR also provides several useful features:

- ✅ Review the current workspace, a branch comparison or a single commit.
- ✅ Apply different instructions to different files. You can add project-specific rules.
- ✅ The agent can inspect complete files and search the repository, not only the changed lines.
- ✅ Findings can include a file, line range, category, severity and explanation.
- ✅ `ocr scan` checks complete files or directories when there is no useful Git diff.
- ✅ Completed reviews can be inspected and compared.

OCR supports several programming languages. Its rules and model analysis can still miss defects, so a completed review is evidence to inspect, not an approval by itself.

### Native Mode and Delegation Mode

OCR supports two ways to use an AI model.

=== "Native Mode"

    OCR uses its own review agent and review pipeline. You configure a supported model provider for OCR.

    ```bash
    ocr config provider
    ocr config model
    ocr llm test
    ```

    Use this mode when you have an API endpoint and credentials that can be used by OCR. The native mode would also be the recommended way to be used inside a standardized CI pipeline.

=== "Delegation Mode"

    Your coding agent performs the AI analysis using its existing model and authentication. OCR still selects the files and resolves the review rules.

    ```bash
    ocr delegate preview
    ```

    No separate LLM provider needs to be configured for OCR. The host agent's authentication, usage limits and costs still apply. Delegation mode might be more sufficient if the developer already has a paid plan for an coding agent. 


!!! info "Important"
	Delegation Mode does not run OCR's complete native review pipeline. The host agent performs the analysis and produces the report within OCR's review workflow. A portable skill describes the review protocol and manages the host's agent. 

### Coding Agent Integrations

You can use OCR with different coding agents. The installation method depends on the agent. The examples below show the documented integrations.

=== "GitHub Copilot CLI"

    Install the OCR CLI first:

    ```bash
    npm install -g @alibaba-group/open-code-review
    ```

    Install the Copilot CLI plugin from the repository:

    ```bash
    copilot plugin install alibaba/open-code-review:plugins/open-code-review
    ```

    The plugin provides the `open-code-review` and `open-code-review-delegate` skills. Ask Copilot CLI to delegate the review, for example:

    ```text
    Use Open Code Review in delegation mode to review
    my current changes against the feature specification.
    ```

    This uses the Copilot CLI session for the AI analysis. It does not turn a Copilot subscription into an API key for OCR Native Mode.

=== "Claude Code"

    Install the OCR CLI first:

    ```bash
    npm install -g @alibaba-group/open-code-review
    ```

    Then add the marketplace and install the plugin from inside Claude Code:

    ```text
    /plugin marketplace add alibaba/open-code-review
    /plugin install open-code-review@open-code-review
    ```

    The plugin provides review commands, including:

    ```text
    /open-code-review:delegate-review
    ```

    Use the delegated command when Claude Code should perform the analysis with its current model and authentication.

=== "Other skill-compatible agents"

    OCR also provides portable Agent Skills. If your coding agent supports the Agent Skills format and can run local commands, install the skills with:

    ```bash
    npx skills add alibaba/open-code-review
    ```

    Select the agent and the `open-code-review-delegate` skill in the installer.

    Check the repository's integration guide for the current support and installation instructions for your agent.

!!! info "VS Code and GitHub Copilot Chat"
    The Copilot CLI plugin and GitHub Copilot Chat in VS Code are different integrations. This walkthrough uses the `ocr` CLI from the VS Code terminal.

### Human Review

An AI review can report a real defect, a false positive or an issue that is already covered by a test. A review with no findings does not prove that the change works.

The human reviewer checks each finding against:

- The expected behaviour in `spec.md`.
- The technical decisions in `plan.md`.
- The ordered work in `tasks.md`.
- The tests and evidence from Section 04.
- The surrounding code and the actual user workflow.

For example, a review might report that the API still reads an image from GridFS before checking `include_image`. The response could look correct while the service still loads every picture. A test that fails if GridFS is opened can confirm or dismiss the finding.

For dashboard pagination, a test might count five cards on each page without noticing a repeated result. Check the card IDs or other distinguishing details, not just the count.

## Development Workflow

### Install and Configure Open Code Review

OCR requires Node.js 18 or later and Git 2.41 or later. Install it from the VS Code terminal:

```bash
npm install -g @alibaba-group/open-code-review
```

Check that the command is available:

```bash
ocr version
```

Choose one of the two modes below. For this course, Delegation Mode is useful when you want to use an existing coding-agent session, such as Copilot CLI, without configuring a second model provider.

=== "Native Mode"

    Configure a provider and a model:

    ```bash
    ocr config provider
    ocr config model
    ocr llm test
    ```

    Follow the prompts to select a supported provider, authenticate and select a model. The exact authentication steps depend on the provider.

    Keep API keys and credentials outside the repository. The CLI runs locally, but code and context sent to the configured provider may leave your machine. Use only a provider approved for the source code you are reviewing.

=== "Delegation Mode"

    Install the appropriate Agent Skill or plugin for your coding agent as described in [Coding Agent Integrations](#coding-agent-integrations).

    For agents that support the portable Agent Skills format, you can install the OCR skills with:

    ```bash
    npx skills add alibaba/open-code-review
    ```

    Select your coding agent and the `open-code-review-delegate` skill during installation.

    You do not need to run `ocr config provider` or `ocr config model`. The host agent supplies the model and authentication.

    Check that OCR is available:

    ```bash
    ocr version
    ```

    Then start the supported coding agent in the IrisLab repository and ask it to use the `open-code-review-delegate` skill.


### Select the Changes to Review

Review the completed feature branch against the branch it will be merged into. For the IrisLab exercises, the target branch is `main`.

First, inspect which files OCR would review:

```bash
ocr review --from origin/main --preview
```

The preview shows the selected files and exclusions without calling the model. Check that the list contains the files changed for your task and does not contain unrelated work.

If the preview is not what you expect, stop and correct the Git state or review range before continuing.

For Delegation Mode, you can also inspect the review scope and the rules assigned to individual files before starting the analysis.

Preview the delegated review scope:

```bash
ocr delegate preview --format json
```

This displays the files assigned to the delegated review.

To inspect the review rules for specific files, run:

```bash
ocr delegate rule src/service.py src/worker.py
```

Replace the example paths with files from your feature branch. This shows which project-specific and language-specific instructions the agent will receive during the review.

!!! info "Complete Repository check"
    `ocr` provides the possibility to check the complete repository with its file content, use the following command:

    ```bash
    ocr scan --path src
    ```

### Review the Changes

Choose the command that matches the mode you configured.

=== "Native Mode"

    Pass the feature specification as background context so the review can consider the intended behaviour:

    ```bash
    ocr review \
      --from origin/main \
      --background-file specs/001-history-pagination/spec.md \
      --format json \
      --output review.json
    ```

    Replace the feature directory with the one created for your assigned issue. The JSON report contains the review status, file coverage and comments. An empty comments list is not proof that every file was reviewed; check the status and coverage summary.

=== "Delegation Mode"

    Start the coding agent with the IrisLab repository as its working directory. Ask it to review the branch against `origin/main` and use the feature specification and plan as context.

    ```text
    Use the open-code-review-delegate skill.

    Review my current feature branch against origin/main.
    Use specs/001-history-pagination/spec.md,
    plan.md and tasks.md as the expected behaviour and scope.

    Review every file selected by OCR. Do not edit files or fix
    findings yet. Report each finding with its file, line,
    severity, explanation and suggested next step.
    Include the review coverage and any files you could not review.
    ```

    Replace the feature directory with the one for your assigned issue. The agent follows OCR's delegated workflow: preview the files, retrieve their review rules, inspect the diffs and surrounding code, then report the findings.

### Review the Findings

Do not ask the AI reviewer to fix every finding automatically. First decide whether each finding is real and whether it matters to the approved feature.

For every finding:

1. Open the cited file and line.
2. Read the surrounding function and follow the relevant call if needed.
3. Compare the behaviour with `spec.md` and `plan.md`.
4. Check the relevant test or reproduce the problem.
5. Decide whether to fix, dismiss or investigate the finding further.

Use the severity as a prioritisation hint, not as proof that a finding is correct.

=== "Task 1"

    ```text
    Does the image-free path skip GridFS entirely?
    Can users see only their own records and pictures?
    Check that the default response is unchanged.
    Cite the file and line for any mismatch.
    ```

=== "Task 2"

    ```text
    Can users reach every result exactly once when paging forward?
    Does Previous restore the same cards?
    Check keyboard access, page boundaries and dashboard totals.
    Cite the file and line for any mismatch.
    ```

### Handle a Finding

A finding is a review comment, not an automatic change request. The **human reviewer** decides whether it is valid and what should happen next.

| Decision | Next step |
|---|---|
| Confirmed defect | Give the finding to the Developer, add or update a regression test, then fix it. |
| False positive | Record why the finding does not apply. Do not change working code just to satisfy the AI. |
| Needs more evidence | Ask the Architect or Developer to investigate without changing the implementation yet. |
| Improvement outside the approved scope | Record it as a separate task or issue. Do not silently expand the current change. |

For a confirmed defect, give the Developer the finding and ask for a focused correction. You can copy the finding from the OCR report into the chat or save the reviewed findings in a Markdown file such as `review-findings.md`. The file is a handoff document you create; OCR does not automatically create a task file for another custom agent.

Example handoff to the Developer:

```text
Fix the confirmed review finding below.

Finding:
- File: services/api/src/irislab_api/services/analysis.py
- Location: <line>
- Problem: The image-free path still reads the image from GridFS.
- Expected behaviour: When include_image=false, do not open GridFS.

First add or update a regression test that fails before the fix.
Then implement the smallest change that satisfies the test.
Follow the existing spec.md and plan.md.
Run the relevant tests and report the changed files.
Do not publish or commit the changes.
```

Use the **Developer** custom agent from Section 03 for the correction. Keep the **Reviewer** separate and read-only. Repeat the review loop if needed.

## Useful Links

- [Alibaba Open Code Review repository](https://github.com/alibaba/open-code-review)
- [Open Code Review: Delegation Skill](https://github.com/alibaba/open-code-review/blob/main/skills/open-code-review-delegate/SKILL.md)
- [Open Code Review: Coding Agent Integrations](https://github.com/alibaba/open-code-review/tree/main/plugins/open-code-review)
- [Open Code Review: CLI Reference](https://github.com/alibaba/open-code-review/blob/main/pages/src/content/docs/en/cli-reference.md)
- [Open Code Review: Quickstart](https://github.com/alibaba/open-code-review/blob/main/pages/src/content/docs/en/quickstart.md)
