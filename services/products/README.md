# Products service

Express API on port `3001` backed by PostgreSQL. At startup it creates the
`products` table if needed and inserts five sample products without duplicating
them on later starts.

## Run

Prerequisites: Node.js, npm, and a running PostgreSQL instance with a database
created for the service.

1. From `services/products`, install dependencies:

   ```sh
   npm install
   ```

2. Copy `.env.example` to `.env` and set `DB_HOST`, `DB_PORT`, `DB_NAME`,
   `DB_USER`, and `DB_PASSWORD` for your PostgreSQL instance. `PORT` defaults
   to `3001`.
3. Start the service:

   ```sh
   npm start
   ```

The configured database user must be allowed to create tables and insert rows
in the selected database.

## Automated tests

Run the Jest endpoint tests from `services/products` with:

```sh
npm test
```

The tests mock PostgreSQL queries and do not require a running database.

## Endpoints

- `GET /health` checks the service and its database connection.
- `GET /metrics` exposes Prometheus metrics, including HTTP request counts and
  durations.
- `GET /products` lists products.
- `GET /products/:id` retrieves a product by its positive integer ID.
- `POST /products` creates a product. JSON fields `name`, `price`, and `stock`
  are required. `name` must be a non-empty string (up to 255 characters),
  `price` a non-negative number, and `stock` a non-negative integer. Product
  names must be unique.

## Test with curl

```sh
curl.exe http://localhost:3001/health
curl.exe http://localhost:3001/products
curl.exe http://localhost:3001/products/1
curl.exe -X POST http://localhost:3001/products -H "Content-Type: application/json" -d "{\"name\":\"Webcam\",\"price\":59.99,\"stock\":12}"
curl.exe http://localhost:3001/metrics
```

Invalid input returns `400` with validation details, unknown products return
`404`, and duplicate names return `409`. Service errors return a JSON error
object with a stable error code and message.
