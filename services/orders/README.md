# Orders service

Express API on port `3003`, backed by PostgreSQL. At startup it creates the
`orders` table if needed. When creating an order, it retrieves the product from
the Products service, verifies its price and available stock, then stores an
order with a snapshot of the unit and total prices.

## Run

Prerequisites: Node.js 18 or newer, npm, a running PostgreSQL instance with a
database created for the service, and the Products service.

1. From `services/orders`, install dependencies:

   ```sh
   npm install
   ```

2. Copy `.env.example` to `.env`. Set `DB_HOST`, `DB_PORT`, `DB_NAME`,
   `DB_USER`, and `DB_PASSWORD` for your PostgreSQL instance. Set `PRODUCTS_URL`
   to the Products service base URL (for example `http://localhost:3001`).
   `PORT` defaults to `3003`.
3. Start the service:

   ```sh
   npm start
   ```

The configured database user must be allowed to create tables.

## Automated tests

Run the Jest endpoint tests from `services/orders` with:

```sh
npm test
```

The tests mock PostgreSQL queries and do not require a running database.

## Endpoints

- `POST /orders` accepts positive integer `userId`, `productId`, and `quantity`.
  The service checks the product price and stock before creating the order.
- `GET /orders` lists orders.
- `GET /orders/:id` retrieves an order by its positive integer ID.
- `GET /health` checks the service and its database connection.
- `GET /metrics` exposes Prometheus request and duration metrics.

If Products is unreachable, returns an unexpected error, or provides invalid
product data, order creation returns `503` and does not create an order. Unknown
products return `404`; insufficient stock returns `409`. Stock is checked at
order time, but this service does not reserve or decrement stock in Products.

## Test with curl

Start PostgreSQL, Products, and Orders, and ensure the Products service has
products available. In PowerShell, check health and create an order for product
`1` (the sample Wireless Mouse has stock at initial Products setup):

```powershell
curl.exe -sS http://localhost:3003/health
curl.exe -sS -X POST http://localhost:3003/orders -H "Content-Type: application/json" -d '{"userId":1,"productId":1,"quantity":2}'
curl.exe -sS http://localhost:3003/orders
curl.exe -sS http://localhost:3003/orders/1
curl.exe -sS http://localhost:3003/metrics
```

Stop Products and repeat the `POST /orders` request to see the explicit `503`
response when the product cannot be checked.
