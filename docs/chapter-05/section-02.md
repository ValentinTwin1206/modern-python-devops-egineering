# Model Context Protocol

## 0.Future plan

**Lernziel:** Die Teilnehmenden erklären den Weg eines Werkzeugaufrufs von VS Code bis zum Zielsystem und prüfen die Verbindung zu fünf MCP-Servern.

### Inhalte

- MCP-Host, Client und Server sowie Tools, Resources und Prompts
- Lokale Kommunikation über stdio und entfernte Verbindungen über Streamable HTTP
- Docker MCP Gateway, Toolkit, Profile und `.vscode/mcp.json`
- Offene Recherche: Agent Security & Governance, insbesondere Rollenrechte und Freigaben

### Praktische Aufgabe

Ein IrisLab-Profil konfigurieren und jeden Server mit einer überprüfbaren Anfrage testen.

| MCP-Server | Erster Funktionstest |
|---|---|
| Context7 | Dokumentation zur installierten FastAPI-Version suchen. |
| GitHub | Offene Issues auflisten und mit dem Repository vergleichen. |
| MongoDB | Collections der Schulungsdatenbank mit Leserechten auflisten. |
| Playwright | Die IrisLab-Anmeldeseite öffnen und sichtbare Bedienelemente benennen. |
| Grafana | Dashboards auflisten und die Datenquelle eines Panels ermitteln. |

Anschließend eine einzelne Änderung am Übungsdashboard vorschlagen lassen, freigeben und im Browser prüfen.

## Applied Project

Bob wants to inspect IrisLab without switching between the browser, GitHub, and Grafana. The [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) lets his coding agent discover and call tools provided by external servers. IrisLab itself needs no code changes.

```mermaid
flowchart LR
    subgraph IDE[VS Code]
        CP[GitHub Copilot] --> Client[MCP client]
    end
    Client <-->|MCP over stdio| GW[Docker MCP Gateway]
    subgraph Servers[MCP servers]
        CT[Context7]
        GH[GitHub]
        PW[Playwright]
        MG[MongoDB]
        GF[Grafana]
    end
    GW <--> CT
    GW <--> GH
    GW <--> PW
    GW <--> MG
    GW <--> GF
    CT <--> Docs[Library documentation]
    GH <--> Repo[GitHub Issues and Actions]
    PW <--> Browser[Browser]
    subgraph Stack[IrisLab Docker Compose]
        F[Streamlit] --> A[FastAPI]
        F --> K[Keycloak]
        A --> DB[(MongoDB and GridFS)]
        A --> I[(InfluxDB)]
        A -->|Logs| Alloy --> Loki
        G[Grafana] --> I
        G --> Loki
    end
    Browser <--> F
    MG <-->|Read only| DB
    GF <-->|Grafana HTTP API| G
```

The diagram shows the intended tool connections, not additional Compose services. A server unavailable in your Docker catalog can also connect directly to VS Code. The [Docker Model Runner](../chapter-04/bonus.md) serves the application at runtime and is not required here.

## Building Blocks

### MCP Hosts, Clients, and Servers

VS Code is the host. Its MCP client connects to the gateway, which forwards requests to the selected servers. For example, the Grafana MCP server translates a request to inspect a dashboard into calls to the Grafana HTTP API. The agent does not need to implement that API itself.

### Tools, Resources, and Prompts

**Tools** perform operations, such as listing dashboards. **Resources** expose readable context, and **prompts** provide reusable message templates. Servers choose which capabilities to offer. Check the tools advertised in your session rather than assuming a particular tool name.

### Docker MCP Gateway and Toolkit

Use the [Docker MCP Toolkit](https://docs.docker.com/ai/mcp-catalog-and-toolkit/get-started/) to select servers from the [catalog](https://hub.docker.com/mcp) and group them in an IrisLab profile. The [gateway](https://docs.docker.com/ai/mcp-catalog-and-toolkit/mcp-gateway/) exposes the profile to VS Code over standard input and output (stdio).

### Agent Security and Governance

Use a training database with a read-only account and a disposable browser profile. Grant only the permissions needed for each exercise. Keep credentials out of prompts and version control. Review proposed writes before approving them.

## Development Workflow

### Configure the Gateway in VS Code

1. Start Docker Desktop, enable the MCP Toolkit if needed, and create an IrisLab profile.
2. Add the available servers from the diagram. Configure access using the toolkit's settings. For Grafana, supply a scoped service account token and the URL reachable from the server container.
3. Add the following entry to `.vscode/mcp.json`, replacing `<your-profile>` with the profile identifier. Run VS Code where the Docker CLI is available.

```json
{
  "servers": {
    "MCP_DOCKER": {
      "type": "stdio",
      "command": "docker",
      "args": ["mcp", "gateway", "run", "--profile", "<your-profile>"]
    }
  }
}
```

VS Code launches the gateway; no separate terminal process is needed. Open **Chat → Configure Tools** and expand **MCP_DOCKER** to inspect the available tools.

### Check Access to GitHub and Context7

Ask the agent to list recent GitHub Actions runs for the training repository and report the workflow name, status, and run URL. Compare one result with the Actions tab. Then look up a FastAPI call in Context7 and check whether the documentation covers the version installed in IrisLab.

### Verify Playwright, MongoDB, and Grafana Connections

Start the [IrisLab development stack](https://github.com/ValentinTwin1206/irislab-compose-project#start-and-stop) and check service readiness from the repository root:

```bash
docker compose ps
```

| Server | First check |
|---|---|
| Playwright | Open the Streamlit sign-in page on port `8501` and report the visible controls. |
| MongoDB | List the training database collections without retrieving images. Use a connection reachable from the MCP server, not the application's administrator account. |
| Grafana | List dashboards and inspect the data source of an existing panel. If there is no dashboard yet, follow the [monitoring lab](../chapter-04/lab.md). |

!!! info "Which localhost?"
    In a separate container, `localhost` refers to that container. On Docker Desktop, use `http://host.docker.internal:3001` for Grafana or `http://host.docker.internal:8501` for Streamlit. On the IrisLab Compose network, use `http://grafana:3000` or `http://frontend:8501`. MongoDB is bound to host loopback by default; use a local MCP server or the Compose network rather than exposing the database publicly.

### Verify a Dashboard Change

Open [Grafana](http://localhost:3001) in your browser and select a training dashboard. Give the agent its name and a narrow request:

```text
Inspect the dashboard and its existing data source using Grafana MCP.
Propose one time-series panel showing failed backend requests over time.
Show the query and wait for approval. Do not change unrelated panels.
After approval, save the panel and report what changed.
```

For this exercise, grant edit access only to the training dashboard. Refresh the page and verify the data source, query, time range, title, and layout. Confirm that the other panels are unchanged. An empty panel may indicate that no failures occurred in the selected period, not a broken MCP connection. Continue in [AI-Assisted Observability](./section-09.md).
