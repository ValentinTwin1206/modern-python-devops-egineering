# AI-Assisted Testing and Validation

## 0.Future plan

**Lernziel:** Die Teilnehmenden prüfen ein Akzeptanzkriterium unabhängig von der Implementierung im Browser und in der Datenbank. Sie unterscheiden eine interaktive Prüfung von einem wiederholbaren Regressionstest.

### Inhalte

| Werkzeug | Prüfgegenstand |
|---|---|
| pytest | Geschäftslogik und API-Verhalten |
| Playwright MCP | Benutzerabläufe und sichtbare Fehlerzustände |
| Playwright Test | Reproduzierbare Browser-Tests in der CI |
| MongoDB MCP | Tatsächlich gespeicherte Daten im Lesemodus |
| Artillery | Antwortzeiten und Verhalten unter Last |

### Praktische Aufgabe

Vor dem Upload eines Testbilds festlegen, welche Änderung in der Oberfläche und in der Datenbank erwartet wird. Mit MongoDB MCP Anzahl, kleinste, größte und mittlere Dateigröße sowie Gesamtgröße anhand des GridFS-Felds `length` erfassen. Den Upload mit Playwright MCP durchführen und die Werte erneut prüfen, ohne Bildinhalte abzurufen. Den wichtigsten Ablauf anschließend als automatisierten Regressionstest festhalten.

## Applied Project

Check the same IrisLab action in the browser and in the training database. Does the stored result match what the user sees?

## Building Blocks

### Playwright MCP and Repeatable Browser Tests

### Read-Only Validation with MongoDB MCP

## Development Workflow

### Translate Acceptance Criteria into Test Cases

### Compare Browser Behavior with Stored Test Data

### Add Regression Tests with pytest and Playwright
