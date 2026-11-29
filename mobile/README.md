# DevOpsPilot mobile app

The Flutter package is named `devopspilot_app`; its displayed app name is
**DevOpsPilot**. The app uses Provider for UI state and an HTTP repository for
the configured REST API. JWTs are stored with
`flutter_secure_storage`; credentials and tokens are not written to app config
or logs.

To explore the complete interface without an API, use **Demo Admin** or
**Demo Viewer** on the Login screen. Demo preview loads sample monitoring
data locally and makes no network requests. Admin preview enables mock Retry and
Rollback actions; Viewer preview remains read-only. Real sign-in continues to
use the configured HTTP API.

## Configuration and run

Edit `assets/config/app_config.json` and set `apiBaseUrl` to the REST API
gateway. The checked-in value, `http://localhost:3002`, is a local development
example. For an Android emulator, use the host machine's emulator address (for
example `http://10.0.2.2:3002`); for a physical device, use an address reachable
on its network.

Install Flutter 3.47 or newer, then from this directory run:

```sh
flutter create --project-name devopspilot_app --platforms android,ios,web .
flutter pub get
flutter run
```

The `flutter create` step generates native and web runner files if they are not
already present.

## API contract

The REST API paths, JSON models, authentication, and role permissions are
defined in [`docs/api-contract.md`](../docs/api-contract.md). All paths are
relative to `apiBaseUrl`; authenticated requests send
`Authorization: Bearer <JWT>`.

The existing Users service does not yet expose the complete monitoring API, so
the pipeline, deployment, service-health, alert, and log routes require a
gateway/backend implementation before those screens can load successfully.
API and configuration failures are shown in the app, and users can retry data
loading.

The web app uses a branded splash screen and the DevOpsPilot SVG app icon from
`web/icons/devopspilot.svg`.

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
