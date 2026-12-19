# Custom Agents and Agent Skills

## 0.Future plan

**Lernziel:** Die Teilnehmenden unterscheiden die Verantwortung einer Agentenrolle von einem wiederverwendbaren Arbeitsablauf und wählen für jede Rolle passende Werkzeuge aus.

### Inhalte

| Rolle unter `.github/agents/` | Verantwortung |
|---|---|
| `architect.agent.md` | Kundenauftrag analysieren, Rückfragen stellen und die Umsetzung planen. |
| `developer.agent.md` | Freigegebene Aufgaben umsetzen und Tests ergänzen. |
| `reviewer.agent.md` | Änderungen mit frischem Kontext unabhängig prüfen und Befunde belegen. |

### Praktische Aufgabe

Die drei Custom Agents definieren und festlegen, wer welche Dateien lesen, ändern oder veröffentlichen darf. Das vorhandene Skill `clients/cli/skills/irislab-cli/SKILL.md` mit einem neuen Skill unter `.github/skills/issue-assessment/SKILL.md` vergleichen: Das erste bedient IrisLab, das zweite strukturiert die Bewertung eines Kundenauftrags. Der Kommentar bleibt bis zur menschlichen Freigabe ein Entwurf.

## Applied Project

Bob receives a customer issue for IrisLab. He asks the **Architect** to plan the change, the **Developer** to implement it, and the **Reviewer** to check the result. He wants the same clear assessment for every issue, so he saves the assessment steps as a skill.

## Building Blocks

### Custom Agents

A [custom agent](https://code.visualstudio.com/docs/agent-customization/custom-agents) gives Copilot a **role**. By default, VS Code looks for project agents in `.github/agents/` at the root of the open workspace folder. If you open the IrisLab repository root, save the Reviewer as `.github/agents/reviewer.agent.md`.

Each role has its own `.agent.md` file. The YAML header between `---` lines sets the agent's name and tools. The Markdown below it tells the agent what to do.

The optional `tools` list acts as an **allowlist**. For example, the Reviewer can read and search files but cannot edit them or run commands:

```yaml
tools: [read, search]
```

An optional **handoff** lets you switch to another agent in the same chat. The next agent keeps the conversation history. For an independent review, start a new chat instead.

### Agent Skills and `SKILL.md`

An [agent skill](https://code.visualstudio.com/docs/agent-customization/agent-skills) describes **how to complete a task**. Copilot can load the steps in `SKILL.md` when a request matches the skill's description. You can also select the skill by typing `/` in chat.

For example, the existing `clients/cli/skills/irislab-cli/SKILL.md` tells an agent to check the CLI installation and session before using IrisLab:

```bash
irislab-cli --version
irislab-cli status
```

The `issue-assessment` skill below follows the same pattern but produces a draft comment. A skill does not grant extra tools.

## Development Workflow

### Configure Custom Agents in VS Code

- Open the IrisLab repository in VS Code and select **Copilot** in Chat.
- To try [handoffs](https://code.visualstudio.com/docs/agent-customization/custom-agents#_handoffs), enable `chat.agentHost.handoffs.enabled` in User Settings and start a new chat. If this experimental setting is unavailable, switch agents manually.
- Create `.github/agents/` at the repository root. Save each example below in the file named in its tab.

=== "Architect"

	Save as `architect.agent.md`. The Architect can inspect code and offer a handoff, but cannot edit files.

	```markdown
	---
	name: Architect
	description: Assess an IrisLab issue and plan the change.
	tools: [read, search, request_agent_handoff]
	---
	Compare the supplied issue with the code. List affected files,
	acceptance criteria, and open questions. Return a plan in chat.
	Once the user approves the plan, call request_agent_handoff:
	- Label: Start implementation
	  Agent: Developer
	  Prompt: Implement the approved plan and run the relevant tests.
	```

=== "Developer"

	Save as `developer.agent.md`. Only this role needs file edits and command execution.

	```markdown
	---
	name: Developer
	description: Implement an approved IrisLab change and test it.
	tools: [read, search, edit, execute]
	---
	Change only the code and tests needed for the approved plan.
	Run the relevant tests. Report changed files, results, and any
	checks you could not run. Do not publish changes.
	```

=== "Reviewer"

	Save as `reviewer.agent.md`. The Reviewer reports findings without changing the code.

	```markdown
	---
	name: Reviewer
	description: Check an IrisLab change against its acceptance criteria.
	tools: [read, search]
	---
	Compare the supplied diff and tests with the acceptance criteria.
	For each problem, cite the file and line, explain the impact,
	and suggest a fix. State what you could not verify.
	```

Run **Chat: Open Customizations** from the Command Palette. Under **Agents**, check that all three roles appear without errors. Keep command approvals enabled: `execute` allows more than running tests.

### Configure the Issue Assessment Skill

- Create `.github/skills/issue-assessment/` at the repository root.
- Save the following as `SKILL.md` inside that folder. The `name` must match the folder name.

```markdown
---
name: issue-assessment
description: Use when assessing an IrisLab customer issue before implementation.
---
1. Summarize the customer's request in one sentence.
2. Check the current behavior against the code. Cite files and lines.
3. Propose a change and list the affected components.
4. Write testable acceptance criteria and list open questions.
5. Return a draft GitHub comment in chat. Do not post it.
```

- Open a new chat, select **Architect**, and paste the issue text after the command. These examples do not require GitHub write access.

```text
/issue-assessment The sign-in button is cut off on narrow screens.
```

- **Check the draft:** Verify the evidence and resolve open questions. Publish the comment yourself only after approval.
- **Start implementation:** Approve the plan separately. Review the handoff prompt and select **Start implementation** to send it to the Developer.
- **Review independently:** Open a new chat, select **Reviewer**, and attach the approved criteria and diff. Check that the review cites evidence without editing files.
