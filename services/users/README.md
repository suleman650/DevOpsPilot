# Users service

Express authentication API on port `3002`, backed by PostgreSQL. At startup it
creates the `users` table if needed. Passwords are stored as bcrypt hashes and
login issues a JWT valid for one hour.

## Run

Prerequisites: Node.js 18 or newer, npm, and a running PostgreSQL instance with
a database created for the service.

1. From `services/users`, install dependencies:

   ```sh
   npm install
   ```

2. Copy `.env.example` to `.env` and set `DB_HOST`, `DB_PORT`, `DB_NAME`,
   `DB_USER`, and `DB_PASSWORD` for your PostgreSQL instance. Set `JWT_SECRET`
   to a private random value at least 32 characters long. `PORT` defaults to
   `3002`.
3. Start the service:

   ```sh
   npm start
   ```

The configured database user must be allowed to create and alter tables.

## Automated tests

Run the Jest endpoint tests from `services/users` with:

```sh
npm test
```

The tests mock PostgreSQL queries and do not require a running database.

## Endpoints

- `POST /users/signup` creates a viewer account. Provide JSON `email` and
  `password`; passwords must be 8-72 bytes. Email addresses are normalized to
  lowercase.
- `POST /users/login` accepts `email` and `password`, and returns a one-hour
  JWT in `token`.
- `GET /users/me` returns the authenticated account. Send the JWT as a Bearer
  token in the `Authorization` header.
- `GET /health` reports that the service process is running without requiring
  database or JWT credentials.
- `GET /metrics` exposes Prometheus request and duration metrics.

Users have a `role` of `viewer` or `admin`. Public signups are always viewers;
to grant admin access, use a trusted database administrator:

```sql
UPDATE users SET role = 'admin' WHERE email = 'admin@example.com';
```

## Test with curl

Run these commands in PowerShell from the service machine. Replace the sample
email/password if needed:

```powershell
curl.exe -sS http://localhost:3002/health
curl.exe -sS http://localhost:3002/metrics
curl.exe -sS -X POST http://localhost:3002/users/signup -H "Content-Type: application/json" -d '{"email":"viewer@example.com","password":"correct-horse-battery"}'
$token = (curl.exe -sS -X POST http://localhost:3002/users/login -H "Content-Type: application/json" -d '{"email":"viewer@example.com","password":"correct-horse-battery"}' | ConvertFrom-Json).token
curl.exe -sS http://localhost:3002/users/me -H "Authorization: Bearer $token"
```

Signup returns `409` if the email is already registered. Invalid login
credentials and missing or invalid Bearer tokens return `401`.
