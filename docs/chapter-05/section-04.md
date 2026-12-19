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

Divide the IrisLab change between three roles. Use the existing `irislab-cli` skill to explore how a reusable procedure differs from a role.

## Building Blocks

### GitHub Copilot Custom Agents

### Agent Skills and `SKILL.md`

## Development Workflow

### Define the Architect, Developer, and Reviewer

### Assign Tools and Permissions to Each Role

### Define the Issue Assessment Skill and Approval Step
