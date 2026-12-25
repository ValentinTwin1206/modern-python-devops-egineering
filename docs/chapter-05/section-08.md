# AI-Assisted Debugging

## 0.Future plan

**Lernziel:** Die Teilnehmenden unterscheiden die Fehlermeldung einer CI-Pipeline von der eigentlichen Ursache und belegen, dass ihre Korrektur den Fehler behebt.

### Inhalte

| Schritt | Werkzeug |
|---|---|
| Fehlgeschlagenen Job und relevante Logzeile finden | GitHub MCP |
| Fehler lokal reproduzieren | Dev Container und pytest |
| Installierte Version mit der dokumentierten API abgleichen | uv und Context7 |
| Aufruf korrigieren und Regression ausschließen | Developer Agent und pytest |
| Erfolgreichen Lauf für den korrigierten Commit prüfen | GitHub Actions und GitHub MCP |

### Praktische Aufgabe

Auf einem separaten Übungsbranch schlägt ein CI-Test bewusst fehl: Die Anwendung verwendet einen API-Aufruf, den die installierte Bibliotheksversion nicht mehr unterstützt. Die Teilnehmenden belegen die Ursache mit Logauszug und Versionsdokumentation. Sie korrigieren den Aufruf, ohne den Test abzuschwächen, und verlinken den fehlgeschlagenen und den erfolgreichen Lauf im Pull Request.

## Applied Project

A GitHub Actions run fails on a training branch. Reproduce the failure and repair the application without weakening the test.

## Building Blocks

### Workflow Runs, Failed Steps, and Logs

### Dependency Versions and API Compatibility

## Development Workflow

### Locate the Failing Step with GitHub MCP

### Reproduce the Failure and Check the API with uv and Context7

### Verify the Fix Locally and in GitHub Actions
