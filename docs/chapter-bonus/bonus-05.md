# Docker Model Runner

## Applied Project

IrisLab can turn the detected eye color into a short sentence using a locally hosted language model. This optional step runs after the FastAPI analysis. Only the color label is sent to the model, not the uploaded photograph.

```mermaid
flowchart LR
    subgraph DOCKER_DESKTOP["Docker Desktop"]
        DMR["Docker Model Runner"]
        MODEL["Small instruct model"]
        DMR --> MODEL
    end

    subgraph COMPOSE["Docker Compose"]
        DC["Dev Container"] --> F
        DC --> A
        F["Frontend"]
        K["Keycloak OIDC"]
        A["Backend"]
        I["InfluxDB"]
        G["Grafana"]
        ALLOY["Grafana Alloy"]
        LOKI["Loki"]

        F <--> K
        F --> A
        F -->|"OpenAI-compatible inference API"| DMR
        A --> I
        I --> G
        A -->|logs| ALLOY
        ALLOY --> LOKI
        LOKI --> G
    end
```


### Project Setup

Sentence generation is disabled by default. In the [IrisLab Compose file](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/compose.yml), uncomment both `models` blocks. The excerpt below shows them enabled. The top-level entry selects the model artifact, and the frontend entry tells Compose which environment variables to inject.

```yaml
services:
  frontend:
    models:
      iris_analysis:
        endpoint_var: MODEL_RUNNER_BASE_URL
        model_var: MODEL_RUNNER_MODEL

models:
  iris_analysis:
    model: ${MODEL_RUNNER_MODEL}
```

## Components

### Docker Model Runner

[Docker Model Runner](https://docs.docker.com/ai/model-runner/) runs models locally. The Compose [models attribute](https://docs.docker.com/reference/compose-file/models/) connects the frontend to the runner without defining a separate application service. Compose pulls the model if needed.

### OpenAI-Compatible API

The frontend appends `/chat/completions` to `MODEL_RUNNER_BASE_URL` and reads `choices[0].message.content` from the [API response](https://docs.docker.com/ai/model-runner/api/). Keep calls on the server side: the local inference endpoint does not require authentication.

## Development Workflow

### Configure Docker Model Runner

Use Docker Compose 2.38.0 or later. Enable Model Runner in Docker Desktop or install the plugin for Docker Engine using the [setup guide](https://docs.docker.com/ai/model-runner/get-started/). Verify the CLI:

```bash
docker model version
```

Set `MODEL_RUNNER_MODEL` in `.env` to an accessible artifact. To download the example model before starting the stack, run:

```bash
docker model pull ai/smollm2:360M-Q4_K_M
```

### Verify Local Inference

Start the [full IrisLab stack](../chapter-01/section-04.md#development-workflow) with the updated Compose configuration so the frontend receives the model endpoint. On the Docker host, confirm that the selected model is available:

```bash
docker model ls
```

Upload a test image and check that the sentence matches the eye-color label returned by the API. `MODEL_RUNNER_TIMEOUT` limits how long the frontend waits. If generation fails, the original analysis should still appear.
