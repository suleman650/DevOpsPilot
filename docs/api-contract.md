# DevOpsPilot REST API contract

This document defines the JSON contract used by the Flutter app. All paths are
relative to the configured `apiBaseUrl`. JSON property names are
case-sensitive. Timestamps are ISO-8601 strings; durations are human-readable
strings such as `"2m 14s"`, `"Running"`, `"Pending"`, or `"Skipped"`.

## Authentication and authorization

All endpoints require a valid JWT in the
`Authorization: Bearer <JWT>` header except `POST /auth/login`. A successful
login returns the token and the authenticated user. Roles are `admin` and
`viewer`; the API must enforce these permissions even if the client also hides
admin-only controls.

| Endpoint | Admin | Viewer |
| --- | :---: | :---: |
| `POST /auth/login` | Yes | Yes |
| `GET /pipelines` | Yes | Yes |
| `GET /pipelines/:id` | Yes | Yes |
| `POST /pipelines/:id/retry` | Yes | No |
| `GET /deployments` | Yes | Yes |
| `POST /deployments/:id/rollback` | Yes | No |
| `GET /services/health` | Yes | Yes |
| `GET /alerts` | Yes | Yes |
| `POST /alerts/:id/ack` | Yes | No |
| `GET /logs` | Yes | Yes |
| `GET /users/me` (session restore) | Yes | Yes |

`POST /auth/login` accepts:

```json
{
  "email": "admin@example.com",
  "password": "example-password"
}
```

On success it returns HTTP `200`:

```json
{
  "token": "<jwt>",
  "user": {
    "id": "user-42",
    "email": "admin@example.com",
    "role": "admin"
  }
}
```

The app also calls `GET /users/me` when restoring a saved login. It requires a
JWT and returns HTTP `200`:

```json
{
  "user": {
    "id": "user-42",
    "email": "admin@example.com",
    "role": "admin"
  }
}
```

## Models

All fields shown below are required unless stated otherwise.

### Pipeline

| Field | Type | Description |
| --- | --- | --- |
| `id` | string or number | Stable pipeline identifier; the app normalizes it to a string. |
| `name` | string | Human-readable pipeline name. |
| `branch` | string | Source branch. |
| `commitMessage` | string | Commit message associated with this pipeline run. |
| `status` | string | `succeeded`, `running`, or `failed`. |
| `updatedAt` | string | ISO-8601 time of the most recent pipeline update. |
| `duration` | string | Elapsed or total duration, formatted for display. |
| `stages` | array of pipeline stage | Exactly five stages, in the order `test`, `build`, `scan`, `registry`, `deploy`. |

A pipeline stage has `name` (one of those five stage names), `status`
(`succeeded`, `running`, `failed`, `pending`, or `skipped`), and `duration`
(display-formatted string).

Example:

```json
{
  "id": "pipe-1048",
  "name": "Production release",
  "branch": "main",
  "commitMessage": "Release v1.8.2 to production",
  "status": "succeeded",
  "updatedAt": "2026-11-28T11:20:00Z",
  "duration": "2m 14s",
  "stages": [
    { "name": "test", "status": "succeeded", "duration": "38s" },
    { "name": "build", "status": "succeeded", "duration": "52s" },
    { "name": "scan", "status": "succeeded", "duration": "21s" },
    { "name": "registry", "status": "succeeded", "duration": "9s" },
    { "name": "deploy", "status": "succeeded", "duration": "14s" }
  ]
}
```

### Deployment

| Field | Type | Description |
| --- | --- | --- |
| `id` | string or number | Stable deployment identifier; the app normalizes it to a string. |
| `service` | string | Human-readable service name. |
| `version` | string | Deployed version or release tag. |
| `environment` | string | Deployment environment, such as `Production` or `Staging`. |
| `status` | string | `succeeded`, `inProgress`, `failed`, or `rolledBack`. |
| `deployedAt` | string | ISO-8601 deployment or rollback time. |

The app marks the latest successful deployment for each service and environment
as `Current`. A rollback restores a previously deployed version in that same
service and environment.

```json
{
  "id": "dep-2091",
  "service": "Products API",
  "version": "v1.8.2",
  "environment": "Production",
  "status": "succeeded",
  "deployedAt": "2026-11-28T11:20:00Z"
}
```

### Service health

| Field | Type | Description |
| --- | --- | --- |
| `name` | string | Human-readable service name. |
| `status` | string | `healthy`, `degraded`, or `down`. |
| `latencyMs` | non-negative number | Latest measured latency in milliseconds. |
| `uptime` | string | Uptime percentage formatted for display, such as `"99.98%"`. |
| `replicas` | non-negative integer | Number of service replicas currently running. |
| `lastRestart` | string | ISO-8601 time of the most recent service restart. |
| `cpuHistory` | array of percentages | CPU utilization samples from oldest to newest, each from 0 to 100. |
| `memoryHistory` | array of percentages | Memory utilization samples from oldest to newest, each from 0 to 100. |
| `lastChecked` | string | ISO-8601 time of the latest health check. |

```json
{
  "name": "Orders",
  "status": "degraded",
  "latencyMs": 248,
  "uptime": "98.72%",
  "replicas": 2,
  "lastRestart": "2026-11-28T10:35:00Z",
  "cpuHistory": [42, 48, 51, 64, 70, 76, 83, 87],
  "memoryHistory": [62, 65, 68, 72, 76, 81, 86, 89],
  "lastChecked": "2026-11-28T11:21:03Z"
}
```

### Alert

| Field | Type | Description |
| --- | --- | --- |
| `id` | string or number | Stable alert identifier; the app normalizes it to a string. |
| `title` | string | Short alert summary. |
| `message` | string | Alert details. |
| `service` | string | Related service or pipeline name. |
| `severity` | string | `info`, `warning`, or `critical`. |
| `createdAt` | string | ISO-8601 alert creation time. |
| `acknowledged` | boolean | Whether an admin has acknowledged the alert. |

```json
{
  "id": "alert-510",
  "title": "Elevated response time",
  "message": "Orders API is responding slower than its 200 ms target.",
  "service": "Orders API",
  "severity": "warning",
  "createdAt": "2026-11-28T11:25:00Z",
  "acknowledged": false
}
```

### Log entry

| Field | Type | Description |
| --- | --- | --- |
| `id` | string or number | Stable log-entry identifier; the app normalizes it to a string. |
| `service` | string | Service slug, such as `orders`, `products`, or `users`. |
| `level` | string | `info`, `warning`, or `error`. |
| `message` | string | Log message. |
| `timestamp` | string | ISO-8601 event time. |

```json
{
  "id": "log-901",
  "service": "orders",
  "level": "warning",
  "message": "Request latency above threshold: 248ms",
  "timestamp": "2026-11-28T11:25:42Z"
}
```

## Endpoints

### `POST /auth/login`

Exchanges credentials for a JWT. No JWT is required. See the request and
response examples in [Authentication and authorization](#authentication-and-authorization).

### `GET /pipelines`

Returns an array of complete pipeline objects, including their five stages:

```json
[
  {
    "id": "pipe-1048",
    "name": "Production release",
    "branch": "main",
    "status": "succeeded",
    "updatedAt": "2026-11-28T11:20:00Z",
    "duration": "2m 14s",
    "stages": [
      { "name": "test", "status": "succeeded", "duration": "38s" },
      { "name": "build", "status": "succeeded", "duration": "52s" },
      { "name": "scan", "status": "succeeded", "duration": "21s" },
      { "name": "registry", "status": "succeeded", "duration": "9s" },
      { "name": "deploy", "status": "succeeded", "duration": "14s" }
    ]
  }
]
```

### `GET /pipelines/:id`

Returns one pipeline object in the same shape as the list item above. Return
`404` if no pipeline has that identifier.

### `POST /pipelines/:id/retry`

Queues a retry for an eligible failed pipeline. The request has no body. Return
HTTP `200` or `202` with:

```json
{ "message": "Retry queued for pipeline pipe-1046." }
```

Return `404` for an unknown pipeline and `409` if the pipeline cannot be
retried in its current state.

### `GET /deployments`

Returns an array of deployment objects:

```json
[
  {
    "id": "dep-2091",
    "service": "Products API",
    "version": "v1.8.2",
    "environment": "Production",
    "status": "succeeded",
    "deployedAt": "2026-11-28T11:20:00Z"
  }
]
```

### `POST /deployments/:id/rollback`

Rolls back an eligible deployment. The request has no body. Return HTTP `200`
or `202` with:

```json
{ "message": "Rollback completed for deployment dep-2091." }
```

Return `404` for an unknown deployment and `409` if it is already rolled back
or cannot be rolled back.

### `GET /services/health`

Returns an array of service-health objects:

```json
[
  {
    "name": "Orders",
    "status": "degraded",
    "latencyMs": 248,
    "uptime": "98.72%",
    "replicas": 2,
    "lastRestart": "2026-11-28T10:35:00Z",
    "cpuHistory": [42, 48, 51, 64, 70, 76, 83, 87],
    "memoryHistory": [62, 65, 68, 72, 76, 81, 86, 89],
    "lastChecked": "2026-11-28T11:21:03Z"
  }
]
```

### `GET /alerts`

Returns an array of alert objects:

```json
[
  {
    "id": "alert-510",
    "title": "Elevated response time",
    "message": "Orders API is responding slower than its 200 ms target.",
    "service": "Orders API",
    "severity": "warning",
    "createdAt": "2026-11-28T11:25:00Z",
    "acknowledged": false
  }
]
```

### `POST /alerts/:id/ack`

Acknowledges an unacknowledged alert. Admin only; the request has no body.
Return HTTP `200` with:

```json
{ "message": "Alert alert-510 acknowledged." }
```

Return `404` for an unknown alert and `409` if it has already been
acknowledged. A subsequent `GET /alerts` reports `acknowledged: true`.

### `GET /logs?service=&level=&q=`

Returns an array of log-entry objects. All query parameters are optional:

| Parameter | Meaning |
| --- | --- |
| `service` | Exact service slug, for example `orders`. |
| `level` | Exact level: `info`, `warning`, or `error`. |
| `q` | Case-insensitive substring matched against `message`. |

When multiple filters are supplied, all are applied (logical AND). An empty or
omitted filter does not restrict results.

Example request: `GET /logs?service=orders&level=warning&q=latency`

```json
[
  {
    "id": "log-901",
    "service": "orders",
    "level": "warning",
    "message": "Request latency above threshold: 248ms",
    "timestamp": "2026-11-28T11:25:42Z"
  }
]
```

## Error responses

Errors use a consistent JSON envelope:

```json
{
  "error": {
    "code": "forbidden",
    "message": "Admin access is required."
  }
}
```

Use HTTP `400` for invalid input, `401` for a missing or invalid JWT,
`403` for a role that cannot perform the operation, `404` for a missing
resource, and `409` for an action that conflicts with the resource's current
state. The Flutter client displays the returned `error.message`.
