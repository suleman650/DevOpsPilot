# Demo, Mock, Fake, Sample, and Hardcoded Audit

## Scope

This audit covers repository-owned source, configuration, documentation, tests,
and tooling. It excludes dependency contents under `node_modules/`, generated
Flutter build output under `mobile/build/`, package lock metadata, and binary
assets. The worktree contains unrelated uncommitted and untracked changes; this
document does not modify them.

## Summary and recommended disposition

“Remove” means the fake behavior should not remain in a production-facing path.
“Replace with real implementation” means a real API or configuration-backed
implementation is required.

## Demo and mock application paths

| Path | What it does | Disposition |
|---|---|---|
| `mobile/lib/repositories/mock_devops_repository.dart` | Implements the complete monitoring repository with hardcoded pipelines, deployments, services, alerts, logs, CPU/memory histories, and fake action mutations. | Replace with real implementation when demo functionality is no longer needed; otherwise keep strictly behind an explicit demo-only entry point. |
| `mobile/lib/providers/devops_provider.dart` | Contains `enterDemoMode`, synthetic `demo-*` users/emails, `isDemoMode`, demo error text, and switching between API and mock repositories. | Remove synthetic demo state from production builds or isolate it behind build/test configuration. The provider's real API state and action flow remain; replace demo mode with real account-only auth. |
| `mobile/lib/screens/login_screen.dart` | Adds “Or explore with sample data,” “Demo Admin,” and “Demo Viewer” controls. Demo roles are synthetic and use no credentials. | Remove the controls from production, or keep behind a documented demo build flavor/test-only configuration. |
| `mobile/lib/screens/dashboard_screen.dart` | Dashboard description says it is “live-looking” and “powered by sample data.” | Replace with normal live-data copy, especially outside demo mode. In demo mode, the explicit demo label may remain. |
| `mobile/lib/screens/dashboard_shell.dart` | App bar role chip appends `• Demo` for demo sessions. | Keep for demo/test builds; remove/demo-gate in production. |
| `mobile/lib/screens/login_screen.dart` | Login footnote tells users demo preview uses sample data and makes no backend requests. | Keep only alongside a demo-gated UI; remove from production sign-in copy. |
| `mobile/lib/main.dart` | Constructs `MockDevOpsRepository()` and injects it into every app startup as the demo repository. | Keep injection for testability/demo build, or remove and replace with real account-only behavior for production. Do not let demo repository become the API repository. |
| `mobile/test/widget_test.dart` | Uses `MockDevOpsRepository()` extensively and adds demo/admin/viewer scenarios, synthetic emails, and test fixture repositories. | Keep test-only. |
| `mobile/test/widget_test.dart` | `_TestRepository` and `_FailingLoginRepository`/`_PendingLoginRepository` are fake repository implementations used to test sign-in and loading behavior. | Keep test-only. |
| `mobile/lib/repositories/devops_repository.dart` | Defines the repository contract but contains no demo behavior itself. | Keep as the production abstraction; it is not a mock implementation. |

## Synthetic UI data and labels

| Path | What it does | Disposition |
|---|---|---|
| `mobile/lib/repositories/mock_devops_repository.dart` | Hardcodes production/staging environment names, versions, pipeline names, commit messages, service names, alerts, logs, timestamps, latency, uptime, replica counts, and chart histories. | Replace with API-backed monitoring data for the real app; keep only as test/demo fixtures. |
| `mobile/lib/models/*.dart` | Model data classes are not seed data themselves, but they are the typed shape used by the mock and HTTP repositories. | Keep. |
| `docs/api-contract.md` | API examples contain synthetic admin/user emails and realistic-looking pipeline, deployment, health, alert, and log values. | Keep as contract documentation, clearly as examples; do not treat examples as runtime seed data. |
| `frontend/index.html` | Placeholder `you@example.com` and generic password guidance are sample UI copy; they do not authenticate until submitted to the real Users API. | Keep as UX placeholder copy; replace with brand-specific copy only if desired. |
| `README.md` | Uses generated `test-*` and `Compose test *` values in runnable examples. | Keep as documentation/test data; clearly mark as disposable examples. |
| `services/users/README.md` | Documents `viewer@example.com`, `admin@example.com`, and `correct-horse-battery` examples. | Keep as local documentation examples, not production defaults. Never add an admin or default account automatically. |
| `services/orders/README.md` | Calls the initially seeded Wireless Mouse a sample product and provides sample order IDs/URLs. | Keep documentation/test examples only. The seeded product itself is addressed below. |
| `services/products/README.md` | Documents five startup products as sample data and provides example requests. | Keep documentation/test examples; startup seed data still needs a separate production decision. |

## Seed and fixture data

| Path | What it does | Disposition |
|---|---|---|
| `services/products/index.js` | `initializeDatabase` unconditionally inserts five fake/catalog seed products: Wireless Mouse, Mechanical Keyboard, USB-C Hub, Laptop Stand, and Noise-Cancelling Headphones, with fixed prices and stock. | Replace with migration/seed scripts that are explicit and environment-gated, or remove automatic insertion for production. If demo products are required, keep only in a local/demo environment. |
| `services/products/README.md` | States that startup inserts five sample products. | Keep documentation for a local/demo seed; update or remove if startup seeding is changed. |
| `tools/traffic-generator/index.js` | Creates three users per run with randomized `traffic-<uuid>@example.test` addresses, signs them in, loads real Products data, and sends random valid and intentionally invalid Orders requests. | Keep as test/load-generation tooling only; run behind the `demo` Compose profile and never expose as a production service. |
| `tools/traffic-generator/README.md` | Documents demo users and demo traffic behavior. | Keep test/tooling documentation. |
| `docker-compose.yml` | Defines the traffic generator under Compose profile `demo`. | Keep profile-gated; do not enable in production or omit the profile explicitly. |
| `services/users/__tests__/index.test.js` | Mock database rows and login/signup credentials are test fixtures. | Keep test-only. |
| `services/products/__tests__/index.test.js` | Mock product row `Desk lamp` and numeric conversion assertions are test fixtures. | Keep test-only. |
| `services/orders/__tests__/index.test.js` | Mock order row data and fixed timestamps/IDs are test fixtures. | Keep test-only. |
| `mobile/test/widget_test.dart` | Contains named pipeline, deployment, alert, log, service-health, and login fixtures. | Keep test-only. |

## Hardcoded URLs and network endpoints

| Path | What it does | Disposition |
|---|---|---|
| `mobile/assets/config/app_config.json` | Sets `apiBaseUrl` to `http://localhost:3002`. | Replace for deployed devices with configurable/reachable API URL or secure runtime/build configuration. `localhost` may remain the local-development default only. |
| `mobile/lib/config/app_config.dart` | Loads and validates the bundled URL; no unrelated URL is hidden here. | Keep; make source/value environment-specific rather than removing URL parsing. |
| `mobile/README.md` | Documents `http://localhost:3002` and emulator `http://10.0.2.2:3002`. | Keep local setup examples; add production configuration guidance rather than baked-in deployment URLs. |
| `docker-compose.yml` | Uses local/Compose URLs for CORS, health checks, inter-service communication, and the frontend. It also hardcodes internal service ports 3001, 3002, and 3003 and database port 5432. | Keep these as container-network defaults only if Compose remains local/dev. The public host ports may remain configurable, as they already are via variables; consistently externalize and validate all internal ports where needed. |
| `frontend/nginx.conf` | Uses Docker upstream names and fixed ports `products:3001`, `users:3002`, and `orders:3003`, plus Docker DNS `127.0.0.11`. | Keep for Compose/container networking. It is real routing, not a mock; do not replace with browser `localhost` routing. |
| `services/users/index.js` | CORS fallback is `http://localhost:8081`; database/service defaults use 3002, but database port and host remain environment-driven. | Replace the CORS fallback with required/deployment configuration for non-local environments. Keep localhost only as a documented local default. |
| `services/products/index.js` | CORS fallback is `http://localhost:8081`; database/service defaults use 3001. | Replace the CORS fallback with required/deployment configuration for non-local environments. Keep localhost only as a documented local default. |
| `services/orders/index.js` | CORS fallback is `http://localhost:8081`; database/service defaults use 3003; `PRODUCTS_URL` is environment-driven with fallback/config examples. | Replace the CORS fallback with required/deployment configuration outside local Compose. Keep localhost examples/test-only. |
| `.env.example` | Sets CORS origin to `http://localhost:8081` and exposes local host port values 5432, 3002, 3001, 3003, and 8081. | Keep local-development template. Replace values in real environments and never commit real secrets. |
| `services/users/.env.example` | Uses `localhost` for DB host and port `3002`/DB port `5432`. | Keep local example; require environment configuration for deployed runs. |
| `services/products/.env.example` | Uses `localhost` for DB host and port `3001`/DB port `5432`. | Keep local example; require environment configuration for deployed runs. |
| `services/orders/.env.example` | Uses `localhost` for DB host, Products URL `http://localhost:3001`, and service/DB ports. | Keep local example; require environment/config replacement for deployed runs. |
| `.vscode/launch.json` | Launches Chrome at `http://localhost:8080`, while Compose publishes the storefront on 8081. | Replace with the correct configurable frontend URL (8081 for Compose) or remove stale launch configuration. This is developer tooling, not runtime production code. |
| `README.md` | Contains many localhost and service-port examples for storefront and all APIs. | Keep as runnable local-development documentation; deployed run instructions should use deployment URLs instead. |
| `services/*/README.md` | Contain localhost URLs and fixed local ports for health, CRUD, metrics, and CORS examples. | Keep local setup/test documentation. |
| `tools/traffic-generator/index.js` | Allows localhost, loopback, Compose service names, and fixed default service URLs/ports. | Keep for local demo/load test only; validate/limit host allowlist and do not deploy it publicly. |

## Hardcoded passwords, secrets, and credentials

| Path | What it does | Disposition |
|---|---|---|
| `.env.example` | Contains placeholders for PostgreSQL password, traffic password, and JWT secret. | Keep placeholders/test setup only; replace every value in real deployments. The placeholder values must never be treated as live credentials. |
| `services/users/.env.example` | Contains `change-me` DB password and service port settings. | Keep as local template; replace or require a secret source. |
| `services/products/.env.example` | Contains `change-me` DB password. | Keep as local template; replace or require a secret source. |
| `services/orders/.env.example` | Contains `change-me` DB password. | Keep as local template; replace or require a secret source. |
| `docker-compose.yml` | Reads DB password/JWT secret from environment, not source literals. It does use fixed local users/database names and service ports. | Keep environment-based secret handling. Add deployment secret management and fail closed for missing values. |
| `README.md` | Documents `correct-horse-battery` for generated example accounts. | Keep as disposable example documentation; never present it as a provisioned account credential. |
| `services/users/README.md` | Documents `correct-horse-battery` and example sample emails. | Keep documentation/test-only; do not create or seed those users. |
| `services/users/__tests__/index.test.js` | Hardcodes test DB credentials, test JWT secret, test password, mock hash, and example emails. | Keep test-only. |
| `services/products/__tests__/index.test.js` | Hardcodes test DB credentials and DB/port/origin values. | Keep test-only. |
| `services/orders/__tests__/index.test.js` | Hardcodes test DB credentials and test Products/localhost URLs. | Keep test-only. |
| `mobile/test/widget_test.dart` | Uses literal `password` and `admin@example.com` values in login and repository tests. | Keep test-only. |
| `docs/api-contract.md` | Uses `"password": "example-password"` in signup/login contract examples. | Keep as a non-secret documentation example. |
| `tools/traffic-generator/index.js` | Requires `TRAFFIC_USER_PASSWORD` and creates generated demo accounts using that shared local password. | Keep test/load-only. It is environment-backed rather than source-hardcoded, but isolate it to demo environments. |
| `tools/traffic-generator/README.md` | Instructs operators to set a local demo password. | Keep documentation for demo tooling. |

## Hardcoded ports and fixed configuration

| Path | What it does | Disposition |
|---|---|---|
| `docker-compose.yml` | Fixed internal ports and host-published ports/defaults: Postgres 5432, Users 3002, Products 3001, Orders 3003, frontend 8081. | Host ports are configurable with variables; keep local defaults. Validate/review internal container ports and deployment overrides. |
| `services/users/index.js` | Defaults `PORT` to 3002 and DB 5432 parsing. | Replace fallback where deployed environments must supply configuration; port validation is real and should remain. |
| `services/products/index.js` | Defaults `PORT` to 3001 and DB 5432 parsing. | Replace fallback where deployed environments must supply configuration; port validation is real and should remain. |
| `services/orders/index.js` | Defaults `PORT` to 3003 and DB 5432 parsing. | Replace fallback where deployed environments must supply configuration; port validation is real and should remain. |
| `services/*/.env.example` | Fixed local port values. | Keep local templates. |
| `mobile/assets/config/app_config.json` | Fixed mobile API port 3002. | Replace with runtime/build environment configuration for each target. |
| `.vscode/launch.json` | Fixed Chrome port 8080. | Replace/remove stale URL or match the configured frontend port. |

## Test-only mocks and dependencies

| Path | What it does | Disposition |
|---|---|---|
| `services/users/__tests__/index.test.js` | Jest mocks PostgreSQL query/bcrypt behavior. | Keep test-only. |
| `services/products/__tests__/index.test.js` | Jest mocks PostgreSQL query behavior. | Keep test-only. |
| `services/orders/__tests__/index.test.js` | Jest mocks PostgreSQL query behavior and uses a loopback Products URL. | Keep test-only. |
| `mobile/test/widget_test.dart` | Fake repositories, mock Flutter clipboard, synthetic users, and demo mode exercise UI behavior. | Keep test-only. |
| `mobile/lib/repositories/mock_devops_repository.dart` | Mock repository is also available at runtime through explicit demo preview. | Keep demo/test-only; isolate with build flavor or remove production controls. |

## Real implementation gaps that should not be mistaken for mocks

- `services/users/index.js` is a real database-backed signup/login implementation.
- `services/products/index.js` and `services/orders/index.js` are real APIs backed
  by PostgreSQL; seed products are the only fake/catalog startup data identified.
- `frontend/app.js` uses real `/api/users`, `/api/products`, and `/api/orders`
  routes.
- `mobile/lib/repositories/http_devops_repository.dart` is a real HTTP
  repository for its supported routes, JWT storage, response parsing, and
  actions.
- The mobile README and API contract identify that the existing Users service
  does not yet expose the full mobile monitoring API. Its pipeline, deployment,
  service-health, alert, and log routes must be implemented or provided through
  a real gateway; that is a missing implementation, not a demo mock itself.
