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
| Continuous Integration | [04.02 · Quality Gates](docs/chapter-04/section-02.md), [04.03 · Integration Tests](docs/chapter-04/section-03.md) |
| Docker Model Runner, lokale Inferenz und OpenAI-kompatible API | [Bonus 05](docs/chapter-bonus/bonus-05.md), unabhängig von Kapitel 05 |
| MCP-Grundlagen, Docker MCP Gateway und VS Code | [Bonus 04](docs/chapter-bonus/bonus-04.md) |
| Vertiefung der Auswertung mit Grafana MCP | [05.07](docs/chapter-05/section-07.md) |

## Ablauf in Kapitel 05

| Abschnitte | Aufgabe und Ergebnis |
|---|---|
| 05.01 + Bonus | Auftrag verstehen, Architektur prüfen und die vier MCP-Server mit je einer kleinen Aufgabe testen. |
| 05.03–04 | Frontend/Backend-Regeln in `services/frontend/AGENTS.md` bzw. `services/backend/AGENTS.md` und `DESIGN.md` festlegen. Architect, Developer und Reviewer definieren. `frontend.instructions.md` nur bei Bedarf als Verweis ergänzen. |
| 05.05 | Der Architect liest das Issue über GitHub MCP. Mit GitHub Spec Kit entstehen `spec.md`, `plan.md` und `tasks.md`. Das Skill `.github/skills/issue-assessment/SKILL.md` bereitet eine Antwort vor. Veröffentlichung erst nach menschlicher Freigabe. |
| 05.06–07 | Der Developer setzt die freigegebene Änderung um. Mit Context7 die API prüfen, im Browser ein Bild hochladen und mit MongoDB MCP die gespeicherten Testdaten kontrollieren. |
| 05.07 | Mit pytest und Playwright das Verhalten prüfen. In Grafana Antwortgröße und Bearbeitungszeit mit und ohne Bilder vergleichen. |
| 05.10 | Alibaba Open Code Review konfigurieren, den Diff prüfen und die Befunde mit Tests und Messwerten für die Kundenabnahme belegen. |

## Redaktionelles Muster

Die Übersicht folgt `Introduction` und `Overview`. Alle zehn Seiten verwenden `Applied Project`, `Building Blocks` und `Development Workflow`. Nur die Unterüberschriften variieren. Ausführbare Konfigurationen und Tests bleiben im IrisLab-Repository.

- [ ] **Agent Security & Governance:** Für 05.02 Rollenrechte, Freigaben, Schutz von Secrets und den Umgang mit nicht vertrauenswürdigen Issue- und Log-Inhalten recherchieren.
