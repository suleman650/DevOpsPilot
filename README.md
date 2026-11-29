# DevOpsPilot

DevOpsPilot is a final-year project that provides an end-to-end DevOps platform
for deploying and monitoring a PostgreSQL-backed microservices application.

## Services

- **Users**: Node.js and Express service
- **Products**: Node.js and Express service
- **Orders**: Node.js and Express service
- **Storefront**: static HTML, CSS, and JavaScript served by nginx at
  `http://localhost:8081`

The mobile monitoring application is located in `mobile/`. Project documentation
and infrastructure resources will be maintained under `docs/`.

## Project Structure

```text
services/
  users/
  products/
  orders/
frontend/
tools/
  traffic-generator/
mobile/
docs/
CONTEXT.md
```

Read [CONTEXT.md](CONTEXT.md) before every development task.

## Run the services with Docker Compose

Prerequisites: Docker Desktop with Docker Compose.

From the project root, copy the example environment file and start the stack:

```powershell
Copy-Item .env.example .env
docker compose up --build
```

Compose starts PostgreSQL and creates separate `devopspilot_users`,
`devopspilot_products`, and `devopspilot_orders` databases on the first run.
The services wait for PostgreSQL to become healthy before starting. Orders
reaches Products at `http://products:3001` over the Compose network. PostgreSQL
data is stored in the `postgres_data` named volume. The sample `.env` values
are for local development; change the passwords and JWT secret outside it.

Open the storefront at `http://localhost:8081`. Its nginx container serves the
static frontend and proxies `/api` requests to the Users, Products, and Orders
services. `CORS_ORIGIN` in `.env` controls the origin allowed by those APIs
(default: `http://localhost:8081`).

Run the following in a second PowerShell window to exercise every HTTP endpoint.
It creates a test user and product, then uses them to create and retrieve an
order:

```powershell
# Users service
curl.exe -i http://localhost:3002/health
curl.exe -i http://localhost:3002/metrics
$email = "test-$([guid]::NewGuid().ToString('N'))@example.com"
$signupBody = @{ email = $email; password = "correct-horse-battery" } | ConvertTo-Json -Compress
$user = curl.exe -sS -X POST http://localhost:3002/users/signup -H "Content-Type: application/json" -d $signupBody | ConvertFrom-Json
$loginBody = @{ email = $email; password = "correct-horse-battery" } | ConvertTo-Json -Compress
$token = (curl.exe -sS -X POST http://localhost:3002/users/login -H "Content-Type: application/json" -d $loginBody | ConvertFrom-Json).token
curl.exe -i http://localhost:3002/users/me -H "Authorization: Bearer $token"

# Products service
curl.exe -i http://localhost:3001/health
curl.exe -i http://localhost:3001/metrics
curl.exe -i http://localhost:3001/products
$productName = "Compose test $([guid]::NewGuid().ToString('N'))"
$productBody = @{ name = $productName; price = 12.50; stock = 10 } | ConvertTo-Json -Compress
$product = curl.exe -sS -X POST http://localhost:3001/products -H "Content-Type: application/json" -d $productBody | ConvertFrom-Json
curl.exe -i "http://localhost:3001/products/$($product.id)"

# Orders service
curl.exe -i http://localhost:3003/health
curl.exe -i http://localhost:3003/metrics
$orderBody = @{ userId = $user.user.id; productId = $product.id; quantity = 2 } | ConvertTo-Json -Compress
$order = curl.exe -sS -X POST http://localhost:3003/orders -H "Content-Type: application/json" -d $orderBody | ConvertFrom-Json
curl.exe -i http://localhost:3003/orders
curl.exe -i "http://localhost:3003/orders/$($order.id)"
```

Stop the stack with `Ctrl+C`, or run `docker compose down`. To also delete the
PostgreSQL data volume and start with empty databases, run
`docker compose down --volumes`.
