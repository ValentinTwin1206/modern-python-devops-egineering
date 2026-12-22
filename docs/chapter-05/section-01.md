# Introduction to AI-SDLC

## 0.Future plan

**Lernziel:** Die Teilnehmenden unterscheiden KI-gestützte Programmierung vom Einsatz eines Agenten im gesamten Softwareentwicklungsprozess. Sie können erklären, welche Entscheidungen beim Menschen bleiben.

### Inhalte

- Klassischer Software Development Life Cycle (SDLC) und KI-Unterstützung von der Anforderungsanalyse bis zur Abnahme
- Unterschied zwischen einem Coding Assistant und einem Agenten, der Werkzeuge aufruft
- Menschliche Freigaben, unbelegte Aussagen und veraltetes Modellwissen

### Praktische Aufgabe

Alice übergibt Bob ein Kunden-Issue. Die Teilnehmenden lassen einen Agenten zunächst ohne Codeänderungen den Weg eines Bildes vom Upload bis zur gespeicherten Analyse beschreiben. Sie vergleichen die Architekturübersicht mit Kapitel 04 und prüfen die genannten Dateien und Funktionen. Welche Aussagen sind belegt, welche Fragen an den Kunden bleiben offen?

## Applied Project

Alice asks Bob to check a customer's description of IrisLab against the running application before proposing a change.

## Building Blocks

### The Software Development Life Cycle (SDLC)

### Coding Assistants, Agents, and Human Decisions

### Context Engineering

**Context engineering** means choosing the information an agent needs for the task at hand. Start with the customer request and the project overview in `README.md`. If the question is about what the application does today, ask the agent to cite the code that supports its answer.

For example, a screenshot can show that IrisLab displays five analyses. It cannot tell you whether the dashboard or the API sets that limit. Give the agent the dashboard code and the API client so it can follow the data. When you move on to implementation, add the [frontend instructions and design guidelines](./section-06.md#frontend-instructions).

## Development Workflow

### Read the Customer Request

### Trace the Current Behavior through IrisLab

### Verify the Agent's Findings against the Code
