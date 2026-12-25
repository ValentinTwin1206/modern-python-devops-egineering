# AI-Assisted Observability

## 0.Future plan

**Lernziel:** Die Teilnehmenden beantworten eine betriebliche Kundenfrage anhand von Messwerten und unterscheiden Daten, die ein Agent lesen kann, von Daten, die Grafana darstellen kann.

### Inhalte

- Bildanzahl und Dateigrößen nach Upload-Zeitpunkt mit MongoDB MCP auswerten
- Vorhandene Grafana-Dashboards, Datenquellen, API-Aufrufzahlen und Fehlerquoten untersuchen
- Abfragen, Zeitraum und Darstellung eines vom Agenten erstellten Dashboards prüfen

### Praktische Aufgabe

Der Kunde meldet steigenden Speicherverbrauch. Sind mehr Bilder hinzugekommen oder sind die Dateien größer geworden? Zwei gleich lange Zeiträume anhand von `uploadDate` und `length` in GridFS vergleichen und mögliche Lücken durch gelöschte Bilder benennen.

Mit Grafana MCP die verfügbaren Datenquellen prüfen und nach Freigabe ein Dashboard für tatsächlich verfügbare Messwerte erstellen. Fehlt eine Datenquelle für die Bildgrößen, die MongoDB-Auswertung getrennt ausweisen. Der Zugriff über MongoDB MCP macht die Daten nicht automatisch in Grafana verfügbar.

## Applied Project

IrisLab storage use has grown. Are users uploading more images, larger images, or both?

## Building Blocks

### GridFS File Sizes and Upload Dates

### Grafana Data Sources, Queries, and Dashboards

## Development Workflow

### Compare Upload Counts and Sizes over Time with MongoDB MCP

### Inspect Available Metrics and Dashboards with Grafana MCP

### Create an Approved Dashboard and Verify Its Queries
