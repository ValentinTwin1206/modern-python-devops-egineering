# Docker MCP Gateway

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
        MG[MongoDB]
        GF[Grafana]
    end
    GW <--> CT
    GW <--> GH
    GW <--> MG
    GW <--> GF
    CT <--> Docs[Library documentation]
    GH <--> Repo[GitHub Issues and Actions]
    subgraph Stack[IrisLab Docker Compose]
        F[Streamlit] --> A[FastAPI]
        F --> K[Keycloak]
        A --> DB[(MongoDB and GridFS)]
        A --> I[(InfluxDB)]
        A -->|Logs| Alloy --> Loki
        G[Grafana] --> I
        G --> Loki
    end
    MG <-->|Read only| DB
    GF <-->|Grafana HTTP API| G
```

The diagram shows the intended tool connections, not additional Compose services. A server unavailable in your Docker catalog can also connect directly to VS Code. The [Docker Model Runner](bonus-05.md) serves the application at runtime and is not required here.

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

The VS Code MCP client connects GitHub Copilot to four servers through the gateway.

| MCP server | What it does | IrisLab example |
|---|---|---|
| Context7 | Looks up library documentation. | Check whether the installed FastAPI version supports a failing call. |
| GitHub | Reads issues and workflow logs. | Trace a failed CI run to the step that caused it. |
| MongoDB | Queries the training database. | Count images and calculate total and average size from GridFS `length` values. |
| Grafana | Reads logs and metrics. | Generate an Explore link for history response sizes. |

### Agent Security and Governance

Use a read-only account for the training database. Grant only the permissions needed for each exercise. Keep credentials out of prompts and version control. Review proposed writes before approving them.

## Development Workflow

### Configure the Gateway in VS Code

1. In Docker Desktop’s classic interface, open **MCP Toolkit → Profiles**. Reuse your IrisLab profile or follow [Set Up Docker MCP Gateway](../chapter-05/section-01.md#set-up-docker-mcp-gateway) to create one.
2. In **Catalog**, use **Add to** to add any missing servers to the profile. Use GitHub to [investigate the issue](../chapter-05/section-02.md#analyse-the-issue), Grafana to [measure the baseline](../chapter-05/section-02.md#reproduce-the-issue), and MongoDB to inspect storage metadata. Add Context7 only if you need library documentation.
3. In **Clients**, select **Connect** next to Visual Studio Code and choose the IrisLab profile when prompted.
4. In the local VS Code window, open **Extensions** and look for **MCP_DOCKER** under installed MCP servers. A local connection does not confirm access from a Dev Container.

### Configure the MCP Servers

Open the IrisLab profile in Docker MCP Toolkit. For each server you added, follow its tab and run the check in Copilot Chat. Inspect the tool call and its result. Keep secrets out of chat and version control.

Before configuring MongoDB or Grafana:

- Start the [IrisLab development stack](../chapter-01/section-04.md#development-workflow).
- In Docker Desktop, open **Containers**, expand the IrisLab Compose project, and confirm that `mongodb` and `grafana` are running.

=== "Context7"

    - Select **Context7** and keep the default settings for public documentation.
    - If prompted, create an API key in your [Context7 account](https://context7.com/dashboard) and save it in the toolkit's secret field.
    - **Check:** Ask Copilot to look up `FastAPI()` using Context7. Compare the documented version with the one installed in IrisLab.

=== "GitHub"

    - Select **GitHub** and sign in through the toolkit.
    - If a token is required, create a fine-grained token for the training repository only.
    - Give the token read access to **Issues** and **Actions**, then save it in the toolkit's secret field.
    - **Check:** Ask Copilot to list open issues and the latest workflow run. Compare the run's name, status, and link with the **Actions** tab on GitHub.

=== "MongoDB"

    - Use an account with the `read` role on the training database only.
    - Choose the host and port for the connection string:
        - IrisLab Compose network: `mongodb:27017`
        - MCP server running directly on the host: `127.0.0.1` with the configured `MONGODB_HOST_PORT`.
    - Save the connection string as a secret. Keep MongoDB bound to the host's loopback address.
    - **Check:** Ask Copilot to list collection names without reading documents or image data.

=== "Grafana"

    - Open [Grafana](http://localhost:3001) and check the [InfluxDB connection](bonus-03.md#grafana).
    - Select **Grafana** in the toolkit and set the server URL:
        - Docker Desktop: `http://host.docker.internal:3001`
        - IrisLab Compose network: `http://grafana:3000`
    - Use a Grafana service account with the **Viewer** role. Save its token in the toolkit's secret field. Keep the account read-only.
    - **Check:** Copy the InfluxDB data source UID from the Grafana settings URL. Ask Copilot to use the Grafana tool to look up its name. Compare the result with Grafana, then [check the baseline](../chapter-05/section-02.md#reproduce-the-issue).

Apply these tools in [AI-Assisted Testing](../chapter-05/section-05.md#verify-the-change).
