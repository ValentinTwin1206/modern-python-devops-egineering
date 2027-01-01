# Monitoring IrisLab

## Purpose

A slow history request raises two questions: how long did the API take, and what did it log at that time? IrisLab records request measurements in InfluxDB and backend logs in Loki. Grafana lets you compare the two over the same time window.

## Building Blocks

The [API middleware](https://github.com/ValentinTwin1206/irislab/blob/b4619753d607f8c9852e42d2a16ff73ab61db362/services/api/src/irislab_api/api/middleware/metrics_middleware.py) writes an `api_requests` point when InfluxDB is configured. `method`, `endpoint`, and `client_ip` are tags; `status_code` and `duration_ms` are fields. `response_bytes` is recorded when a suitable response declares its length. A telemetry write failure is logged without replacing the API response.

Alloy discovers Docker containers via the mounted Docker socket, selects the Compose `backend` service, and forwards its logs to Loki. A read-only socket mount still confers Docker API access. In this development stack Loki is internal to the Compose network; Grafana can query it at `http://loki:3100`.

## Development Workflow

Start the [full Compose stack](../chapter-01/section-04.md#development-workflow), including the backend. In the browser, sign in to the app and open the dashboard to generate requests. From the **Docker host** at the IrisLab root, check the monitoring services:

```bash
docker compose ps influxdb grafana alloy loki
```

### InfluxDB

Open [InfluxDB](http://localhost:8086) using your local `.env` settings. In **Data Explorer**, select the configured bucket (`api_metrics` in the example), a time range covering your requests, and the `api_requests` measurement. Select the `status_code` field so each request contributes one observation rather than one per field.

### Grafana

Open [Grafana](http://localhost:3001) with the administrator credentials from your local configuration. Under **Connections → Add new data source**, choose **InfluxDB**, select **Flux**, and use `http://influxdb:8086`. Grafana runs inside Compose, so `localhost` there would point back to Grafana. Set the organization and bucket to your configured values (`irislab` and `api_metrics` in the examples); supply a token with read access to the bucket and select **Save & test**.

Create a **Time series** panel with that data source. In the code editor enter this Flux query, substituting your bucket name if different. It counts status observations per minute for each series:

```flux
from(bucket: "api_metrics")
  |> range(start: v.timeRangeStart, stop: v.timeRangeStop)
  |> filter(fn: (r) => r._measurement == "api_requests" and r._field == "status_code")
  |> aggregateWindow(every: 1m, fn: count, createEmpty: true)
```

For a single total, replace the last operation with `|> group() |> count()` and use a **Stat** panel. To see which endpoint contributed each request, use a **Table** panel with the same source, range and filter, replacing the last operation with these Flux stages:

```flux
  |> group()
  |> keep(columns: ["_time", "client_ip", "endpoint", "_value"])
  |> rename(columns: {_time: "Time", client_ip: "Requester", endpoint: "Endpoint", _value: "StatusCode"})
  |> sort(columns: ["Time"], desc: true)
```

Add **Loki** as a second data source using `http://loki:3100`. In **Explore**, select Loki and query `{job="docker/backend"}` for the same time range. Look for backend messages around the request rather than expecting one log line per metric.

## Expected Results

Both data sources should pass **Save & test**. New requests should appear in the table with their endpoints and statuses. If the data source works but the panel is empty, check the time range, bucket, and backend `INFLUXDB_*` settings. For missing logs, inspect `docker compose logs alloy loki` from the host. Keep the named volumes if you want to compare later runs.
