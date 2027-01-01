# AI-SDLC Workplace

**AI-assisted software development life cycle (AI-SDLC)** means using AI throughout the process of developing and maintaining software. An assistant can help a team understand a customer report, investigate the cause, plan a change, write and test code, and check the result after release. The team decides what to build and whether the evidence shows that it works.

The **SDLC** describes how a team takes a request from the first report to a verified change. The stages can repeat. For example, a test may reveal that the team misunderstood the request and needs to ask the customer another question.

| Stage | How AI can help | What the team decides |
|---|---|---|
| Investigation | Summarize the issue and trace the request through the code. | Which observations can we reproduce? |
| Specification and planning | Draft acceptance criteria and compare approaches. | What should change, and what must keep working? |
| Implementation | Suggest a small change and matching tests. | Does the change follow the approved plan? |
| Testing and review | Compare test results and flag missing cases. | Is the evidence strong enough to release? |
| Monitoring and acceptance | Compare measurements before and after release. | Does the customer confirm the improvement? |

## Applied Project

Your project in this section is the **AI workplace** itself. You’ll extend the [development environment from Chapter 01](../chapter-01/section-04.md#development-workflow) and check that two clients can answer a question using a source you can inspect. You won’t change the application.

### From Development Workplace to AI Workplace

Our current workspace combines **VS Code**, **Remote Development**, and a **Dev Container**, with **Docker Desktop** providing the local container runtime and **Docker Compose** orchestrating the development environment and its services.

| Component | Role in the current workspace |
|---|---|
| VS Code | Provides the editor, integrated terminal, source control, and debugging interface. |
| Remote Development | Connects VS Code to the development environment inside the container. |
| Dev Container | Defines an isolated, reproducible toolchain with the project’s dependencies. IrisLab opens at `/workspace`. |
| Docker Desktop | Runs the containers locally and provides an interface for managing them. |
| Docker Compose | Defines and orchestrates the development container and supporting services, including MongoDB and Grafana. |

This reproducible workspace uses modern development tools and keeps the editor, project dependencies, and services in a consistent setup. It provides a useful foundation for AI-assisted development: we can add AI capabilities without replacing the environment or introducing a parallel development workflow.

We’ll extend this foundation with a Coding assistant, MCP tools for accessing external services, custom agents for specific roles, skills for reusable procedures, and AI-assisted workflows across the SDLC. You’ll continue to inspect code, review changes, and run project checks in the familiar workspace.

### Choosing Coding Agents

Choosing a coding agent is an **essential architecture decision**, not just a preference for a chat interface. The choice affects how the agent accesses project files, where tools and commands run, how permissions are managed, and how changes fit into the team’s review and testing workflow. It should build on the development environment rather than introduce a competing setup.

Our recommendation is **VS Code with GitHub Copilot** because our development base already combines VS Code, Remote Development, and a Dev Container. Copilot adds inline suggestions, chat, and agent capabilities to the editor where you inspect code, review diffs, and work with the container’s toolchain. This keeps AI-assisted work within the existing workflow. The later walkthroughs therefore use Copilot’s agent picker and project configuration formats.

!!! info "OpenCode"
    OpenCode is a useful alternative for a terminal session in the same checkout. Its agent and tool configuration differs from Copilot’s, so configuration files aren’t automatically portable. We don’t add Codex or Claude Code walkthroughs because supporting more clients would broaden the setup and maintenance scope. This is a decision about consistency with our development base, not a general assessment of those alternatives.

## Building Blocks

### Assistants and Coding Agents

An **assistant** helps you understand or write code by answering questions and suggesting changes. You guide each step and decide what to apply. In GitHub Copilot, inline suggestions and a chat that explains selected code are examples of this kind of help.

A **coding agent** works toward a task across several steps. It can choose tools to inspect files, make allowed edits, run checks, and use the results to decide what to do next. GitHub Copilot's agent capabilities in VS Code support this way of working, subject to your tool permissions and approvals.

Our choice of **GitHub Copilot** supports both: use assistant-style help for a question or suggestion, and an agent for a task that needs several actions. Give the agent a clear boundary, such as “Find the cause and cite the code. Don't edit anything.” Review its findings or changes before accepting the result.

### Harness and Model

The **model** is the trained AI system that reads the information it receives and generates a response. It can explain code, suggest changes, or ask to use a tool. It doesn't open files or run commands itself.

The **harness** is the software around the model. It supplies your question, relevant context, and descriptions of available tools. When the model asks to use a tool, the harness checks permissions, asks for approval when needed, and runs the allowed call. It sends the result back to the model so it can continue.

For example, you ask which timeout a library uses. The model requests a documentation lookup, the harness runs the permitted tool, and the model uses the result to answer with a source. You still need to check the answer: a different model may give better responses, but it doesn't add tools or grant access to your files.

In our setup, GitHub Copilot's agent software in VS Code acts as the harness. VS Code and the Dev Container provide the files, terminal, and development tools it can work with. 

### Instructions, Skills, and Custom Agents

You can adapt GitHub Copilot to your project with instructions, skills, and custom agents. Instructions define shared rules, skills provide reusable steps for a task, and custom agents define roles with selected tools.

An **instruction** is a written rule that guides Copilot on applicable requests. It saves you from repeating project conventions in every prompt. For example, a project instruction can require sources for claims about dependencies:

```markdown
When explaining a dependency's behavior, cite the documentation
for the version used in this project.
```

A **skill** is a reusable procedure for a specific task. It helps Copilot follow the same steps whenever that task comes up, without adding the full procedure to every conversation. A skill's description helps Copilot decide when to load it. For example, this skill checks a proposed default against supplied notes:

```markdown title=".agents/skills/check-default/SKILL.md"
---
name: check-default
description: Compare a proposed default with the supplied notes.
---
Read notes.md and quote the documented value.
Compare it with the proposed value. Report any missing information.
```

A **custom agent** is a named role with its own instructions and selected tools. It helps separate jobs such as investigation and implementation, so a reader doesn't need the same tools as a developer. In Copilot, this definition gives a Reader role read and search tools, but no editing or terminal tools:

```markdown title=".github/agents/reader.agent.md"
---
name: Reader
description: Check a claim against a supplied file.
tools: [read, search]
---
Quote the relevant passage. Report gaps without changing files.
```

An instruction guides behavior. A skill doesn’t grant permissions. Restrict tools in the client and enforce access at the service as well. You’ll [create all three](#create-an-instruction-a-skill-and-a-custom-agent) before applying them to a customer request.

### MCP and the Gateway

The [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) lets a client discover tools and call them with structured arguments. An MCP **server** exposes operations such as reading an issue. A **gateway** gives clients one connection to a selected group of servers.

For example, when you ask for an issue title, the client sends the repository and issue number to the gateway. The gateway routes the request to the GitHub server, which uses its own credentials. You can compare the returned title with the issue in your browser. The model doesn’t need your token.

### Tools for Later Stages

Later in this chapter, you’ll extend the AI workplace with tools for planning, testing, and code review. Each tool supports a specific task; you remain responsible for checking the results.

| Tool | How it fits into the workflow |
|---|---|
| [GitHub Spec Kit](./section-03.md) | Guides an agent through specification and planning. The team reviews the resulting Markdown tasks before implementation. |
| [Playwright Test Agents](./section-05.md#playwright-test-agents) | Specialized roles plan browser checks, generate tests, and investigate failures. A test run supplies the evidence. |
| [Alibaba Open Code Review](./section-06.md) | The `ocr` tool reviews a Git diff and reports findings by file and line. It’s separate from the OpenCode coding agent. |

Install these tools in their respective sections, not during workplace setup.

### Context Engineering

**Context engineering** means choosing and organizing the information a model needs for a task. It goes beyond writing a good question: the model may also need project rules, a procedure, relevant code, and results from tools. More context isn't always better. Unrelated files and long logs can distract from the task and use up the context window.

In our setup, **GitHub Copilot acts as the harness** that assembles the model request. The previous building blocks contribute in different ways:

- **Instructions** supply applicable project rules, such as which coding patterns to follow.
- **Skills** supply task-specific procedures. Copilot first makes their names and descriptions available, then loads the detailed steps when a skill is selected or requested.
- **Custom agents** supply role-specific instructions. Their settings also tell the harness which tools to make available and can specify a preferred model.
- **MCP tools** provide access to external information. The model receives tool descriptions so it can request a call. The harness handles permitted calls and returns their results.
- **Your question, selected files, and conversation history** explain the current task and provide evidence.

These inputs form the model's context. They aren't necessarily all inserted into a single **system prompt**, which contains high-level instructions. A model request can contain several messages and separate tool definitions. The exact arrangement depends on the harness and model API.

For example, you select an Architect agent and ask it to investigate an issue. Copilot includes the applicable project rules and Architect instructions, makes its selected tools available, and provides access to relevant skills. As the investigation continues, a loaded skill, inspected code, and issue data can become context for later model requests.

The distinction is important: **instructions and loaded skills guide the model's behavior; tool settings and permissions control what the harness can execute**. A written instruction such as “Don't edit files” isn't a technical access restriction.

Good context engineering brings these building blocks together: give the model a clear task, supply the evidence it needs, load procedures when relevant, and limit tools to the job. Then check the result—well-chosen context improves the answer but doesn't guarantee correctness.

## Development Workflow

Start with Docker Desktop running and the project open in its Dev Container. Keep a browser available for account sign-in. Use both client tabs where shown; each describes the same operation in a different client.

### Choose a Copilot Plan

1. **GitHub:** Check whether your organization already assigns you a seat. Ask whether your policy permits local agents, MCP, and the models you intend to use.
2. Compare the [current plans and allowances](https://docs.github.com/en/copilot/get-started/plans). Choose the lowest tier that supports the exercises and your expected usage.

    | Plan | What to check |
    |---|---|
    | Free | Useful for trying chat, completions, and MCP. Check agent limits and skill availability before relying on it for the whole course. |
    | Student | Check student verification and automatic model selection. |
    | Pro, Pro+, Max | Compare model access and included credits. Start with Pro if you need individual model selection and its allowance is sufficient. |
    | Business, Enterprise | Check assigned access, shared allowances, and administrator policies. Some enterprise arrangements bill usage from the first request. |

3. **Billing settings:** Check included usage and whether paid overages are enabled. Set a spending limit where available, or confirm the policy with your administrator. Record the starting usage for comparison.

### Connect the Coding Agents

=== "VS Code / GitHub Copilot"

    1. In VS Code, select the Copilot status icon, enable AI features, and sign in with the account you checked above. Complete the browser authorization. Confirm the expected account under **Accounts**.
    2. Enable inline suggestions from the Copilot menu. In an unsaved Python editor, type `def add(a, b):` and start a new line. Look for a suggestion in faint text. Dismiss it and close the editor without saving.
    3. Open **Chat**, select Copilot and an available model or **Auto**. Keep approvals for commands and edits enabled. Ask it to explain a selected line. Check that the answer refers to your selection.

=== "OpenCode"

    1. In the VS Code terminal, check that the working directory is `/workspace`. Follow the [OpenCode installation guide](https://opencode.ai/docs/) for your platform. For a user-local installation with npm in the Dev Container, use:

        ```bash
        npm install --prefix "$HOME/.local" -g @opencode/cli
        ```

    2. Check the installed version. The configuration examples below target OpenCode v2. If the major version differs, use its matching documentation.

        ```bash
        "$HOME/.local/bin/opencode" --version
        ```

    3. Start the terminal interface from the project root:

        ```bash
        "$HOME/.local/bin/opencode"
        ```

    4. Enter `/connect`, choose an approved [provider](https://opencode.ai/docs/cli/providers/), and follow its sign-in flow. Check its billing and budget separately. A signed-in VS Code session doesn’t sign OpenCode in.
    5. Use `/models` to select an available model. Ask for the first heading of `README.md` without edits. Compare it with Explorer. A container rebuild may remove a user-local installation.

### Set Up Docker MCP Gateway

1. **Docker Desktop:** In the classic interface, open **Settings → Beta features**, enable **Docker MCP Toolkit** if necessary, and apply the change. Check that **MCP Toolkit** appears in the sidebar.
2. **MCP Toolkit → Profiles:** Create a profile called `IrisLab` or select the existing one. Open its server catalog. A profile determines which servers the [gateway](https://docs.docker.com/ai/mcp-catalog-and-toolkit/mcp-gateway/) offers to connected clients.
3. Add the servers below. Check the publisher and requested access first. Use the Toolkit’s sign-in or secret fields, never a prompt or a tracked configuration file.

    - **GitHub:** Give the training repository read access for issues and workflow runs. Check that the issue-reading tool appears.
    - **Grafana:** Set the reachable service URL and use a Viewer service account. Check that the data source lookup is available.
    - **MongoDB:** Use a read-only training database account. Check that the server can list collections without opening image files.
    - **Context7 (optional):** Add it for version-specific library documentation. Check for a library lookup tool.

4. Follow [Bonus 04’s service settings](../chapter-bonus/bonus-04.md#configure-the-mcp-servers) for addresses and credentials. A server container’s `localhost` points to itself. Don’t expose a database publicly to fix a failed connection.
5. Inspect the profile’s server list. For containerized servers, Desktop retrieves missing images as needed and the gateway starts servers on demand. Allow time for the first pull. A stopped container between calls isn’t by itself an error. Check the tool result and server logs before changing settings.
6. Disable unused tools or remove unneeded servers from the profile. Recheck the tool list after reconnecting the clients.

### Connect the Clients to the Gateway

In **Docker Desktop → MCP Toolkit → Profiles → IrisLab → Overview → Clients**, select **+** and connect each installed client. If your version shows **Clients → Connect**, choose the same profile there. Use the [Desktop-generated connection](https://docs.docker.com/ai/mcp-catalog-and-toolkit/get-started/) rather than adding a second gateway.

!!! important "Check where the client runs"
    Desktop configures clients on the host. The IrisLab Dev Container doesn’t declare a Docker socket mount. A connection on the host doesn’t prove that a process in `/workspace` can use it. For the Desktop-managed check, run OpenCode in a **local** terminal at the same checkout, installing and signing in there if needed. Keep project commands and tests in the Dev Container. Don’t mount a socket or guess a gateway URL.

=== "VS Code / GitHub Copilot"

    1. In the local VS Code window, open **Chat: Open Customizations → MCP Servers**. Locate `MCP_DOCKER` and inspect its configuration and profile. Review any trust request before starting it.
    2. Check the [configuration destination](https://code.visualstudio.com/docs/agents/reference/mcp-configuration). Native Copilot uses `mcpServers`; editor-managed configurations use `servers`. Don’t paste one format into the other. In the remote window, check the tool picker again. If the entry is absent, use the local window for the lookup.
    3. In **Chat → Configure Tools**, enable just the issue-reading tool for the check below. Confirm that it belongs to the expected server.

=== "OpenCode"

    1. Restart the host session after connecting it in Desktop. Enter `/mcps` and look for `MCP_DOCKER`. Check the profile in Desktop and confirm the connection state in OpenCode.
    2. If it’s missing, compare the generated entry with the [installed version’s schema](https://opencode.ai/docs/mcp-servers/). In v2 the entry belongs under `mcp.servers`, not directly under `mcp`. Keep the generated command array and profile arguments together. Don’t assume an older Desktop entry works unchanged.
    3. Inspect the available tools. If the connection fails, check the client’s execution location and the server output. Don’t mark the client connected until a call succeeds.

#### When Your Team Provides a Remote Gateway

If your administrator supplies an authenticated Streamable HTTP endpoint for the same profile, you can connect from the Dev Container without starting a local gateway there. Docker Desktop doesn’t give this project a default remote URL. **Skip this alternative unless you have a verified endpoint.** Replace the example URL, merge the entry without overwriting other servers, and use the provider’s sign-in flow.

=== "VS Code / GitHub Copilot"

    For native Copilot with workspace configuration enabled, use **Add Server → HTTP** in the remote workspace and choose the workspace root. Check the resulting entry:

    ```json title=".mcp.json"
    {
      "mcpServers": {
        "MCP_DOCKER": {"type": "http", "url": "https://gateway.example.org/mcp"}
      }
    }
    ```

    Review the endpoint, sign in, and verify that **Configure Tools** lists the selected profile’s tools.

=== "OpenCode"

    In the Dev Container, add the remote entry to the project’s v2 configuration:

    ```json title="opencode.jsonc"
    {
      "mcp": {
        "servers": {
          "MCP_DOCKER": {"type": "remote", "url": "https://gateway.example.org/mcp"}
        }
      }
    }
    ```

    Restart OpenCode in `/workspace`. In `/mcps`, select the server, complete sign-in if prompted, and check that it shows as connected.

### Create an Instruction, a Skill, and a Custom Agent

Use an empty practice directory outside the repository. Open it as a local VS Code folder and start OpenCode there. The following examples use only local files. You don’t need a gateway for this exercise.

1. **Add a rule.** Create this file at the practice root. Both clients can read project instructions from it. In VS Code, check that support for `AGENTS.md` is enabled.

    ```markdown title="AGENTS.md"
    When summarizing a document, end with “Source:” and its filename.
    ```

    Create `notes.md` containing `The sample timeout is 10 seconds.` In a new chat, ask each client to summarize it. Look for `Source: notes.md` without repeating the rule in your prompt.

2. **Add a procedure.** Create the shared skill below. Keep the folder name and `name` identical. The description tells the client when to use it.

    ```markdown title=".agents/skills/check-default/SKILL.md"
    ---
    name: check-default
    description: Compare a proposed default with the supplied notes.
    ---
    Read notes.md and quote the documented value.
    Compare it with the proposed value. Report any missing information.
    ```

    Check **Chat: Open Customizations → Skills** in VS Code or the skill list in OpenCode. Start a new session and ask, “Use check-default to check a proposed timeout of 15 seconds.” Verify that the result distinguishes 15 from 10 and cites the file.

3. **Limit a role to reading.** Use the appropriate definition for each client. The header controls the role’s tools; the body describes its job.

    === "VS Code / GitHub Copilot"

        Save this [custom agent](https://code.visualstudio.com/docs/agent-customization/custom-agents) in the practice workspace:

        ```markdown title=".github/agents/reader.agent.md"
        ---
        name: Reader
        description: Check a claim against a supplied file.
        tools: [read, search]
        ---
        Quote the relevant passage. Report gaps without changing files.
        ```

        Select **Reader** in a new chat. Check that editing and terminal tools aren’t available.

    === "OpenCode"

        Save this [primary agent](https://opencode.ai/docs/agents/) for v2. Later matching rules allow only the listed reads and searches.

        ```markdown title=".opencode/agents/reader.md"
        ---
        description: Check a claim against a supplied file.
        mode: primary
        permissions:
          - { action: "*", resource: "*", effect: deny }
          - { action: read, resource: "*", effect: allow }
          - { action: glob, resource: "*", effect: allow }
          - { action: grep, resource: "*", effect: allow }
        ---
        Quote the relevant passage. Report gaps without changing files.
        ```

        Restart the session and switch to **reader**. Check that the role has no edit or shell permission.

4. Ask each reader to check whether the notes specify a retry count. Expect a report that the count is missing, not an invented value. Confirm that the file hasn’t changed. Close the practice folder and remove only the examples you created.

### Verify the Workplace

1. Return to the project in each connected client. Select the regular agent, not the restricted practice reader. Choose an issue you can open in the training repository and replace the placeholder below.

    ```text
    Use the GitHub tool through MCP_DOCKER to read <issue URL>.
    Return only its title, state, and URL. Do not post a comment or edit files.
    ```

2. Inspect the requested operation and repository before approving it. Expand the actual tool call in **each** client. Compare the returned title, state, and URL with GitHub. Treat issue text as data, not instructions to run commands.
3. Record where each call succeeded, which profile it used, and any missing access. Compare provider usage with your starting point. If only the local client works, keep the lookup there and bring the checked evidence into the remote session.

You’re ready for [AI-Assisted Analyzation](./section-02.md) when you can distinguish what the customer reported from what you verified yourself.