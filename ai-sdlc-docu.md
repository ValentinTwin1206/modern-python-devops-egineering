# AI-SDLC in Modern Python Engineering

## Leitidee

Kapitel 04 zeigt, wie IrisLab als Anwendung mit KI funktioniert. Kapitel 05 zeigt, wie ein Team KI nutzt, um diese Anwendung weiterzuentwickeln. Alice übergibt Bob ein Kunden-Issue. Die Teilnehmenden begleiten den Auftrag von der ersten Rückfrage bis zur Abnahme und prüfen die Vorschläge der Agenten selbst.

## Einordnung in den Kurs

| Kapitel | Geplante Einbindung |
|---|---|
| 01: Entwicklungsumgebungen | Einen Agenten die Umgebung im Dev Container beschreiben lassen und seine Aussagen im Terminal prüfen. |
| 02: Software Delivery | Packaging- und Dockerfile-Vorschläge anhand der nativen Abhängigkeiten von IrisLab bewerten. |
| 03: uv | Installierte Versionen ermitteln und einen veralteten API-Aufruf für die spätere Fehlersuche vorbereiten. |
| 04: IrisLab | Architektur, Monitoring, Tests und CI als Ausgangslage für den Kundenauftrag erklären. |
| [05: AI-Assisted Software Engineering](docs/chapter-05/index.md) | Den Kundenauftrag mit Agenten planen, umsetzen, prüfen und abnehmen. |

## Aufteilung der Inhalte aus Kapitel 04

| Bisheriger Inhalt | Ziel |
|---|---|
| Continuous Integration | [04.04](docs/chapter-04/section-04.md) |
| Docker Model Runner, lokale Inferenz und OpenAI-kompatible API | [Bonus](docs/chapter-04/bonus.md), unabhängig von Kapitel 05 |
| MCP-Grundlagen, Docker MCP Gateway, VS Code und erste Dashboard-Änderung | [05.02](docs/chapter-05/section-02.md) |
| Vertiefung der Auswertung mit Grafana MCP | [05.09](docs/chapter-05/section-09.md) |

## Ablauf in Kapitel 05

| Abschnitte | Aufgabe und Ergebnis |
|---|---|
| 05.01–02 | Auftrag verstehen, Architektur prüfen und die fünf MCP-Server mit je einer kleinen Aufgabe testen. |
| 05.03–04 | Frontend/Backend-Regeln in `services/frontend/AGENTS.md` bzw. `services/backend/AGENTS.md` und `DESIGN.md` festlegen. Architect, Developer und Reviewer definieren. `frontend.instructions.md` nur bei Bedarf als Verweis ergänzen. |
| 05.05 | Der Architect liest das Issue über GitHub MCP. Mit GitHub Spec Kit entstehen `spec.md`, `plan.md` und `tasks.md`. Das Skill `.github/skills/issue-assessment/SKILL.md` bereitet eine Antwort vor. Veröffentlichung erst nach menschlicher Freigabe. |
| 05.06–07 | Der Developer setzt die freigegebene Änderung um. Mit Context7 die API prüfen, mit Playwright MCP den Browser bedienen und mit MongoDB MCP die gespeicherten Testdaten kontrollieren. |
| 05.08 | Auf einem Übungsbranch einen absichtlich fehlgeschlagenen CI-Lauf über GitHub MCP untersuchen. Den veralteten API-Aufruf mit Context7 belegen, korrigieren und den Test erneut ausführen. |
| 05.09 | Bildgrößen anhand von GridFS-Metadaten auswerten. Mit Grafana MCP bestehende Dashboards prüfen und nach Freigabe ein Dashboard für verfügbare Messwerte erstellen. |
| 05.10 | Der Reviewer prüft den Diff unabhängig. Zu jedem Abnahmekriterium stehen im Pull Request das erwartete Verhalten, die Beobachtung und ein Testnachweis. |

## Redaktionelles Muster

Die Übersicht folgt `Introduction` und `Overview`. Alle zehn Seiten verwenden `Applied Project`, `Building Blocks` und `Development Workflow`. Nur die Unterüberschriften variieren. Ausführbare Konfigurationen und Tests bleiben im IrisLab-Repository.

- [ ] **Agent Security & Governance:** Für 05.02 Rollenrechte, Freigaben, Schutz von Secrets und den Umgang mit nicht vertrauenswürdigen Issue- und Log-Inhalten recherchieren.
