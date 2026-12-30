# Benchmark Host

## Purpose

The benchmark host is the reference fixed external target for apples-to-apples exit-node comparison runs.

For this project, the benchmark host is expected to be deployed behind Caddy on a public HTTPS domain such as:

- `benchmark.example.com`

The benchmark host should not be treated as a general-purpose application server. It exists only to provide stable benchmark endpoints.

## Current Deployment Assumption

- `exit-node-a` can host the first benchmark service
- `exit-node-a` is also one of the available Tailscale exit nodes
- when `benchmark.example.com` is hosted on `exit-node-a`, `exit-node-a` must not be measured in the same fixed-target run that targets `benchmark.example.com`
- if `exit-node-a` itself needs to be measured in fixed-target mode, use a second benchmark host on another public machine

## Why A Dedicated Service

General-purpose web applications running on an exit node are poor benchmark targets because they introduce:

- application-level routing and middleware
- possible authentication behavior
- compression/content variability
- database and app-runtime variability
- caches unrelated to raw network performance

The benchmark host should instead expose narrow-purpose endpoints.

## Required Endpoints

### `GET /ping`

Purpose:
- low-overhead latency probe

Behavior:
- returns a small fixed body
- returns `200 OK`
- sets `Cache-Control: no-store`

### `GET /download/{size}`

Purpose:
- deterministic download throughput measurement

Behavior:
- returns a response body of exactly `{size}` bytes
- supports benchmark-friendly sizes such as `1m`, `5m`, `10m`, `25m`, `50m`, `100m`
- sets `Cache-Control: no-store`
- supports query-string cache busting

### `POST /upload`

Purpose:
- upload throughput measurement

Behavior:
- accepts request body bytes and discards them
- returns `200 OK`
- may return metadata such as bytes received and elapsed server time
- sets `Cache-Control: no-store`

## Host Selection Rules

### Rule 1

If the fixed benchmark host is deployed on `exit-node-a`, do not include `exit-node-a` in a run that targets `benchmark.example.com`.

### Rule 2

If the user wants to measure `exit-node-a` in fixed external-target mode, use a second benchmark host on a different public machine.

### Rule 3

If a direct node-local diagnostic benchmark is desired, that is a separate benchmark mode and must not be mixed into fixed external-target comparisons.

## Suggested Caddy Layout

Example virtual host:

```caddyfile
benchmark.example.com {
    reverse_proxy 127.0.0.1:9387
}
```

Note:
- compression should likely be disabled or carefully controlled for the download endpoints used in throughput tests
- benchmark responses must not be cached

## Service Deployment Model

- public DNS: `benchmark.example.com`
- Caddy terminates TLS
- benchmark service listens on localhost, for example `127.0.0.1:9387`
- service is dedicated to benchmark endpoints only

## Future Expansion

Potential second host:

- `benchmark2.example.com`

Use case:
- benchmarking `exit-node-a` while keeping fixed-target mode valid
