# AI-Assisted Testing and Observability

**Testing** checks whether a change behaves as expected. **Observability** uses measurements and logs to explain what happened while the application was running.

## Applied Project

Bob has implemented [image-free history](./section-06.md#compare-the-responses). Alice asks two questions: Does the customer still get the same results? How much less data does the API send?

## Building Blocks

### Repeatable Regression Tests

Use **pytest** to check the API response and **Playwright** to check the existing dashboard. Playwright MCP lets you explore a user action interactively. A saved Playwright test repeats that action in CI.

### Storage and Traffic

GridFS `length` measures the bytes in a stored file. The API’s `response_bytes` measures the response body when `Content-Length` is available. Omitting pictures can reduce traffic without reducing storage. Use **MongoDB MCP** for file metadata and **Grafana MCP** for request metrics and logs.

## Development Workflow

### Verify One Upload

Use an isolated training account. In a chat with read-only MongoDB tools, count its GridFS files and sum their `length` values without reading image data. Upload one sample through the dashboard with Playwright MCP. Check that a new result appears and repeat the metadata query. Expect one additional file if IrisLab stored one original.

### Automate the Checks

Ask the **Developer** to extend the existing tests:

```text
Use pytest to compare the default history response with include_image=false.
Check that IDs, order and results match. Only the default should include
image_base64. Fail the test if the image-free request reads from GridFS.
Use Playwright to check that the dashboard still shows the uploaded result.
Run both tests and report the results.
```

### Compare Both Requests

1. With the same account and no new uploads, request `GET /api/v1/analyses` several times. Repeat with `?include_image=false` in a separate time window. Record both intervals. The API tags requests by path, not query string.
2. Give the **Architect** the intervals, InfluxDB data source UID and [Section 01 query](./section-01.md#history-response-size). Use `/performance-analysis` to compare `response_bytes` and `duration_ms` and check Loki for failed requests.
3. Open the Grafana Explore links. Compare bytes per successful response and API handling time separately. A smaller response does not prove the customer’s screen loaded faster.

Attach the test results, time windows and charts to the pull request for [AI-assisted review](./section-10.md).