# DevOpsPilot mobile app

The Flutter app is named `devopspilot_app`. It uses Provider for UI state and an
HTTP repository for the configured REST API. JWTs are stored with
`flutter_secure_storage`; credentials and tokens are not written to app config
or logs.

To explore the complete interface without an API, use **Preview as Admin** or
**Preview as Viewer** on the Login screen. Demo preview loads sample monitoring
data locally and makes no network requests. Admin preview enables mock Retry and
Rollback actions; Viewer preview remains read-only. Real sign-in continues to
use the configured HTTP API.

## Configuration and run

Edit `assets/config/app_config.json` and set `apiBaseUrl` to the REST API
gateway. The checked-in value, `http://localhost:3002`, is a local development
example. For an Android emulator, use the host machine's emulator address (for
example `http://10.0.2.2:3002`); for a physical device, use an address reachable
on its network.

Install Flutter 3.27 or newer, then from this directory run:

```sh
flutter create --project-name devopspilot_app --platforms android,ios,web .
flutter pub get
flutter run
```

The `flutter create` step generates native and web runner files if they are not
already present.

## Expected API contract

All paths are relative to `apiBaseUrl`. Authenticated requests send
`Authorization: Bearer <JWT>`.

- `POST /users/login`: `{ "email": "...", "password": "..." }`; returns
  `{ "token": "...", "user": { "id": 1, "email": "...", "role": "admin" } }`.
- `GET /users/me`: returns `{ "user": { "id": 1, "email": "...", "role": "viewer" } }`
  and is used to restore a saved session.
- `GET /pipelines`, `/deployments`, `/services/health`, `/alerts`, and `/logs`:
  return arrays whose fields match the mobile models.
- `POST /pipelines/{id}/retry` and `POST /deployments/{id}/rollback`: return an
  optional `{ "message": "..." }`.

The existing Users service supports the login and session routes. The current
backend does not yet expose the pipeline, deployment, service-health, alert, or
log gateway routes, so those require a gateway/backend implementation before
those screens can load successfully. API and configuration failures are shown
in the app, and users can retry data loading.

## Roles and actions

The API-provided role controls permissions. Viewers can inspect all monitoring
screens but cannot trigger actions. Admins can retry failed pipelines and roll
back deployments that have not already been rolled back. Both actions require
confirmation; the API result appears in a snackbar.

## Structure

- `lib/config/app_config.dart` reads the base URL from the bundled config file.
- `lib/models/` contains auth, pipeline, deployment, health, alert, and log
  models.
- `lib/repositories/devops_repository.dart` defines the repository interface.
- `lib/repositories/http_devops_repository.dart` implements API calls, response
  parsing, and secure JWT storage.
- `lib/repositories/mock_devops_repository.dart` supplies local sample data for
  the explicit demo-preview buttons.
- `lib/providers/devops_provider.dart` manages auth, loading, error, and screen
  data state.
- `lib/screens/` contains Login, Dashboard, Deployments, Service Health, Alerts,
  and Logs screens.
- `lib/widgets/` contains shared UI components and action confirmations.
