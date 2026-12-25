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

### Docker MCP Gateway

The [Docker MCP Gateway](https://docs.docker.com/ai/mcp-catalog-and-toolkit/mcp-gateway/) connects VS Code to several MCP servers through one connection. It sends each tool call to the right server and returns the result to VS Code.

With the [Docker MCP Toolkit](https://docs.docker.com/ai/mcp-catalog-and-toolkit/get-started/), you can group servers from the [catalog](https://hub.docker.com/mcp) into an IrisLab profile. You can then add or remove servers without changing the VS Code configuration.

### MCP Servers, Clients, and Capabilities

An **MCP server** gives the agent access to a system such as Grafana. An **MCP client** discovers what the server offers, sends requests, and receives results. The **host** is the application that runs the client, here VS Code.

In IrisLab, the client talks to the local gateway over standard input and output (**stdio**). A remote server can use **Streamable HTTP** instead.

When the client connects, it checks which capabilities the server offers:

| Capability | What it provides | Example |
|---|---|---|
| Tool | An action the agent can perform | List dashboards. |
| Resource | Information the client can read | A database schema. |
| Prompt | A reusable set of instructions | A template for reviewing a failed CI run. |

### IrisLab Client and Servers

The VS Code MCP client connects GitHub Copilot to five servers through the gateway.

| MCP server | What it does | IrisLab example |
|---|---|---|
| Context7 | Looks up library documentation. | Check whether the installed FastAPI version supports a failing call. |
| GitHub | Reads issues and workflow logs. | Trace a failed CI run to the step that caused it. |
| Playwright | Controls a browser. | Check the Streamlit sign-in page on a mobile screen. |
| MongoDB | Queries the training database. | Count images and calculate total and average size from GridFS `length` values. |
| Grafana | Reads and edits dashboards. | Add a chart of failed API requests after approval. |

### Agent Security and Governance

Use a training database with a read-only account and a disposable browser profile. Grant only the permissions needed for each exercise. Keep credentials out of prompts and version control. Review proposed writes before approving them.

## Development Workflow

### Configure the Gateway in VS Code

1. Start Docker Desktop, enable the MCP Toolkit if needed, and create an IrisLab profile.
2. Add the five servers from the table to the profile.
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

### Configure the MCP Servers

Open the IrisLab profile in Docker MCP Toolkit. Follow the steps in each tab and run the final check in Copilot Chat. Keep secrets out of chat and version control.

Before configuring Playwright, MongoDB, or Grafana:

- Start the [IrisLab development stack](https://github.com/ValentinTwin1206/irislab-compose-project#start-and-stop).
- Run `docker compose ps` from the project root to confirm the services are running.

=== "Context7"

    - Select **Context7** and keep the default settings for public documentation.
    - If prompted, create an API key in your [Context7 account](https://context7.com/dashboard) and save it in the toolkit's secret field.
    - **Check:** Ask Copilot to look up `FastAPI()` using Context7. Compare the documented version with the one installed in IrisLab.

=== "GitHub"

    - Select **GitHub** and sign in through the toolkit.
    - If a token is required, create a fine-grained token for the training repository only.
    - Give the token read access to **Issues** and **Actions**, then save it in the toolkit's secret field.
    - **Check:** Ask Copilot to list open issues and the latest workflow run. Compare the run's name, status, and link with the **Actions** tab on GitHub.

=== "Playwright"

    - Select **Playwright** and use a fresh browser profile.
    - Choose the Streamlit URL that the browser container can reach:
        - Docker Desktop: `http://host.docker.internal:8501`
        - IrisLab Compose network: `http://frontend:8501`
    - **Check:** Ask Copilot to open that URL with Playwright and list the sign-in controls. Compare them with [Streamlit](http://localhost:8501) in your browser.

=== "MongoDB"

    - Use an account with the `read` role on the training database only.
    - Choose the host and port for the connection string:
        - IrisLab Compose network: `mongodb:27017`
        - MCP server running directly on the host: `127.0.0.1` with the configured `MONGODB_HOST_PORT`.
    - Save the connection string as a secret. Keep MongoDB bound to the host's loopback address.
    - **Check:** Ask Copilot to list collection names without reading documents or image data.

=== "Grafana"

    - Open [Grafana](http://localhost:3001) and choose a training dashboard. If none exists, complete the [monitoring lab](../chapter-04/lab.md) first.
    - Select **Grafana** in the toolkit and set the server URL:
        - Docker Desktop: `http://host.docker.internal:3001`
        - IrisLab Compose network: `http://grafana:3000`
    - Give a Grafana service account view access to the dashboard. Save its token in the toolkit's secret field.
    - **Check:** Ask Copilot to list dashboards and identify one panel's data source. Compare the result with Grafana.

    **Try an edit:**

    - Ask Copilot to propose a chart of failed API requests over time for the training dashboard.
    - Review the query before approving the change. Grant edit access only to that dashboard.
    - Ask Copilot to add the panel. Refresh Grafana and verify that nothing else changed.

Continue in [AI-Assisted Observability](./section-09.md).
