# Code Review and Customer Acceptance

## 0.Future plan

**Lernziel:** Die Teilnehmenden bewerten eine KI-generierte Änderung unabhängig und erklären dem Kunden anhand überprüfbarer Nachweise, welche Anforderungen erfüllt sind.

### Inhalte

- Diff mit Spezifikation, Akzeptanzkriterien, Architektur und Frontend-Standards abgleichen
- Abhängigkeiten, Abwärtskompatibilität, Testabdeckung und CI-Ergebnisse prüfen
- Technische Befunde von offenen Punkten für die Kundenabnahme unterscheiden

### Praktische Aufgabe

Der Reviewer prüft den Pull Request in einer frischen Sitzung. Die Teilnehmenden verifizieren seine Befunde und dokumentieren für jedes Akzeptanzkriterium erwartetes Verhalten, Beobachtung und Testnachweis. Anschließend lassen sie einen abschließenden Issue-Kommentar mit folgender Struktur entwerfen:

```markdown
## Implementation Summary
## Fulfilled Requirements
## Technical Changes
## Validation Results
## Performance Observations
## Known Limitations
## Customer Acceptance Checklist
```

Den Entwurf gegen die Nachweise prüfen und erst nach menschlicher Freigabe über GitHub MCP veröffentlichen.

## Applied Project

The Reviewer checks the pull request independently. Bob uses the evidence to explain what changed and what the customer still needs to verify.

## Building Blocks

### Independent Review and Project Standards

### Acceptance Criteria and Test Evidence

## Development Workflow

### Compare the Diff with the Approved Specification

### Record Expected Behavior, Observations, and Test Results

### Review and Publish the Customer Response with GitHub MCP
