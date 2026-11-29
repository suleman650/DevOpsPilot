# Traffic generator

Generates low-volume demo traffic against the local Users, Products, and Orders
services. It creates three demo users, signs them in, then submits orders at
random intervals. About 5% of orders intentionally use an unknown product or an
oversized quantity; these failures are logged by the generator and counted by
the Orders service metrics.

Set `TRAFFIC_USER_PASSWORD` in `.env` to a local demo password (8-72 bytes), then
start the demo profile from the repository root:

```sh
docker compose --profile demo up --build
```

`REQUESTS_PER_SECOND` controls the average request rate. It defaults to `1` and
is capped at `20`. Stop the generator and services with `Ctrl+C`.
