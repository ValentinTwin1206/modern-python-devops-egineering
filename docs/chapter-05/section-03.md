# Context Engineering

## 0.Future plan

**Lernziel:** Die Teilnehmenden untersuchen, wie sich der bereitgestellte Projektkontext auf die Qualität einer KI-generierten Frontenderweiterung auswirkt.

### Inhalte

| Artefakt | Aufgabe |
|---|---|
| `README.md` | Projektübersicht |
| `CONTRIBUTING.md` | Entwicklungsprozesse und Qualitätsprüfungen |
| `AGENTS.md` | Agentenspezifische Arbeitsregeln |
| `DESIGN.md` | Visuelle Gestaltungsrichtlinien |
| `constitution.md` | Nicht verhandelbare Grundsätze | 
| `frontend.instructions.md` | Optionaler Copilot-Verweis, falls die lokale `AGENTS.md` nicht berücksichtigt wird |

### Praktische Aufgabe

Aus dem bestehenden IrisLab-Dashboard ein Designsystem für Farben, Typografie, Abstände und wiederverwendbare Komponenten ableiten. Gestaltungsregeln und Arbeitsanweisungen getrennt festhalten:

```text
services/frontend/
├── AGENTS.md
├── DESIGN.md
├── app.py
├── api/
└── tests/
```

Die Teilnehmenden lassen dieselbe kleine Frontenderweiterung in zwei frischen Sitzungen vom gleichen Code-Stand aus erstellen: einmal ohne und einmal mit den neuen Kontextdateien. Anschließend vergleichen sie die visuelle Konsistenz, die Wiederverwendung vorhandener Komponenten und den manuellen Korrekturaufwand.

## Applied Project

Use the existing Streamlit dashboard as a reference for a new IrisLab view. Which design decisions should the agent reuse?

## Building Blocks

### Repository Context and Frontend Instructions

### Visual Standards and Accessibility

## Development Workflow

### Capture Frontend Rules in `AGENTS.md`

### Document Dashboard Patterns in `DESIGN.md`

### Compare the Same Change with and without Project Context
