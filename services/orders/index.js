require("dotenv").config();

const express = require("express");
const { Pool } = require("pg");
const promClient = require("prom-client");

const app = express();
const metricsRegistry = new promClient.Registry();
const requestCounter = new promClient.Counter({
  name: "orders_http_requests_total",
  help: "Total number of HTTP requests handled by the orders service",
  labelNames: ["method", "route", "status_code"],
  registers: [metricsRegistry],
});
const requestDuration = new promClient.Histogram({
  name: "orders_http_request_duration_seconds",
  help: "HTTP request duration in seconds for the orders service",
  labelNames: ["method", "route", "status_code"],
  registers: [metricsRegistry],
});

promClient.collectDefaultMetrics({ register: metricsRegistry });

const requiredDatabaseVariables = [
  "DB_HOST",
  "DB_PORT",
  "DB_NAME",
  "DB_USER",
  "DB_PASSWORD",
];
const missingDatabaseVariables = requiredDatabaseVariables.filter(
  (variable) => process.env[variable] === undefined,
);

if (missingDatabaseVariables.length > 0) {
  throw new Error(
    `Missing required database environment variables: ${missingDatabaseVariables.join(", ")}`,
  );
}

if (!process.env.PRODUCTS_URL) {
  throw new Error("Missing required environment variable: PRODUCTS_URL");
}

let productsUrl;
try {
  productsUrl = new URL(process.env.PRODUCTS_URL);
} catch (error) {
  throw new Error("PRODUCTS_URL must be a valid HTTP or HTTPS URL");
}
if (!["http:", "https:"].includes(productsUrl.protocol)) {
  throw new Error("PRODUCTS_URL must be a valid HTTP or HTTPS URL");
}
const productsBaseUrl = productsUrl.toString().replace(/\/+$/, "");

const databasePort = Number(process.env.DB_PORT);
if (!Number.isInteger(databasePort) || databasePort < 1 || databasePort > 65535) {
  throw new Error("DB_PORT must be an integer between 1 and 65535");
}

const servicePort = Number(process.env.PORT || 3003);
if (!Number.isInteger(servicePort) || servicePort < 1 || servicePort > 65535) {
  throw new Error("PORT must be an integer between 1 and 65535");
}

const corsOrigin = process.env.CORS_ORIGIN || "http://localhost:8081";

const pool = new Pool({
  host: process.env.DB_HOST,
  port: databasePort,
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
});

pool.on("error", (error) => {
  console.error("Unexpected PostgreSQL pool error:", error);
});

app.use((req, res, next) => {
  res.set("Access-Control-Allow-Origin", corsOrigin);
  res.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");
  res.vary("Origin");
  next();
});
app.use(express.json({ limit: "100kb" }));
app.use((req, res, next) => {
  const start = process.hrtime.bigint();
  res.on("finish", () => {
    const labels = {
      method: req.method,
      route: req.route?.path || "unmatched",
      status_code: String(res.statusCode),
    };
    requestCounter.inc(labels);
    requestDuration.observe(
      labels,
      Number(process.hrtime.bigint() - start) / 1e9,
    );
  });
  next();
});
app.use((req, res, next) => {
  if (req.method === "OPTIONS") {
    return res.sendStatus(204);
  }
  return next();
});

app.get("/health", async (req, res) => {
  try {
    await pool.query("SELECT 1");
    res.json({ status: "ok", database: "connected" });
  } catch (error) {
    console.error("Orders service health check failed:", error);
    res.status(503).json({
      status: "unavailable",
      error: {
        code: "DATABASE_UNAVAILABLE",
        message: "Database connection is unavailable",
      },
    });
  }
});

app.get("/metrics", async (req, res, next) => {
  try {
    res.set("Content-Type", metricsRegistry.contentType);
    res.end(await metricsRegistry.metrics());
  } catch (error) {
    next(error);
  }
});

app.post("/orders", async (req, res, next) => {
  const { userId, productId, quantity } = req.body || {};
  const errors = [];

  if (!Number.isInteger(userId) || userId < 1) {
    errors.push("userId must be a positive integer");
  }
  if (!Number.isInteger(productId) || productId < 1) {
    errors.push("productId must be a positive integer");
  }
  if (!Number.isInteger(quantity) || quantity < 1) {
    errors.push("quantity must be a positive integer");
  }

  if (errors.length > 0) {
    return res.status(400).json({
      error: { code: "VALIDATION_ERROR", message: "Invalid order data", details: errors },
    });
  }

  let productResponse;
  try {
    productResponse = await fetch(
      `${productsBaseUrl}/products/${productId}`,
      { signal: AbortSignal.timeout(5000) },
    );
  } catch (error) {
    console.error("Products service request failed:", error);
    return res.status(503).json({
      error: {
        code: "PRODUCTS_SERVICE_UNAVAILABLE",
        message: "The Products service is unavailable; the order was not created",
      },
    });
  }

  if (productResponse.status === 404) {
    return res.status(404).json({
      error: {
        code: "PRODUCT_NOT_FOUND",
        message: `Product ${productId} was not found`,
      },
    });
  }
  if (!productResponse.ok) {
    console.error(
      `Products service returned HTTP ${productResponse.status} for product ${productId}`,
    );
    return res.status(503).json({
      error: {
        code: "PRODUCTS_SERVICE_UNAVAILABLE",
        message: "The Products service could not verify the product; the order was not created",
      },
    });
  }

  let product;
  try {
    product = await productResponse.json();
  } catch (error) {
    console.error("Products service returned invalid JSON:", error);
    return res.status(503).json({
      error: {
        code: "PRODUCTS_SERVICE_UNAVAILABLE",
        message: "The Products service returned an invalid response; the order was not created",
      },
    });
  }

  if (
    !product ||
    product.id !== productId ||
    typeof product.price !== "number" ||
    !Number.isFinite(product.price) ||
    product.price < 0 ||
    product.price > 99999999.99 ||
    !Number.isInteger(product.stock) ||
    product.stock < 0
  ) {
    console.error(`Products service returned invalid product data for product ${productId}`);
    return res.status(503).json({
      error: {
        code: "PRODUCTS_SERVICE_UNAVAILABLE",
        message: "The Products service returned invalid product data; the order was not created",
      },
    });
  }

  if (product.stock < quantity) {
    return res.status(409).json({
      error: {
        code: "INSUFFICIENT_STOCK",
        message: `Only ${product.stock} units of product ${productId} are available`,
      },
    });
  }

  try {
    const unitPrice = product.price.toFixed(2);
    const totalPriceCents =
      BigInt(unitPrice.replace(".", "")) * BigInt(quantity);
    const totalPrice = `${totalPriceCents / 100n}.${String(totalPriceCents % 100n).padStart(2, "0")}`;
    const result = await pool.query(
      `INSERT INTO orders (user_id, product_id, quantity, unit_price, total_price)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, user_id, product_id, quantity, unit_price, total_price, created_at`,
      [userId, productId, quantity, unitPrice, totalPrice],
    );
    return res.status(201).json(result.rows[0]);
  } catch (error) {
    return next(error);
  }
});

app.get("/orders", async (req, res, next) => {
  try {
    const result = await pool.query(
      `SELECT id, user_id, product_id, quantity, unit_price, total_price, created_at
       FROM orders
       ORDER BY id`,
    );
    return res.json(result.rows);
  } catch (error) {
    return next(error);
  }
});

app.get("/orders/:id", async (req, res, next) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id < 1) {
    return res.status(400).json({
      error: { code: "INVALID_ORDER_ID", message: "id must be a positive integer" },
    });
  }

  try {
    const result = await pool.query(
      `SELECT id, user_id, product_id, quantity, unit_price, total_price, created_at
       FROM orders
       WHERE id = $1`,
      [id],
    );
    if (result.rowCount === 0) {
      return res.status(404).json({
        error: { code: "ORDER_NOT_FOUND", message: `Order ${id} was not found` },
      });
    }
    return res.json(result.rows[0]);
  } catch (error) {
    return next(error);
  }
});

app.use((req, res) => {
  res.status(404).json({
    error: { code: "NOT_FOUND", message: "The requested endpoint was not found" },
  });
});

app.use((error, req, res, next) => {
  if (res.headersSent) {
    return next(error);
  }

  if (error.type === "entity.parse.failed") {
    return res.status(400).json({
      error: { code: "INVALID_JSON", message: "Request body must contain valid JSON" },
    });
  }
  if (error.type === "entity.too.large") {
    return res.status(413).json({
      error: { code: "PAYLOAD_TOO_LARGE", message: "Request body must be 100kb or smaller" },
    });
  }

  console.error("Orders service request failed:", error);
  return res.status(500).json({
    error: { code: "INTERNAL_SERVER_ERROR", message: "An unexpected server error occurred" },
  });
});

async function initializeDatabase() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS orders (
      id SERIAL PRIMARY KEY,
      user_id INTEGER NOT NULL CHECK (user_id > 0),
      product_id INTEGER NOT NULL CHECK (product_id > 0),
      quantity INTEGER NOT NULL CHECK (quantity > 0),
      unit_price NUMERIC NOT NULL CHECK (unit_price >= 0),
      total_price NUMERIC NOT NULL CHECK (total_price >= 0),
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `);
}

async function start() {
  await initializeDatabase();
  const server = app.listen(servicePort, () => {
    console.log(`Orders service listening on port ${servicePort}`);
  });

  const shutdown = () => {
    server.close(async (error) => {
      if (error) {
        console.error("Failed to close orders service:", error);
        process.exitCode = 1;
      }
      await pool.end();
    });
  };
  process.once("SIGINT", shutdown);
  process.once("SIGTERM", shutdown);
}

if (require.main === module) {
  start().catch(async (error) => {
    console.error("Failed to start orders service:", error);
    await pool.end();
    process.exitCode = 1;
  });
}

module.exports = { app, initializeDatabase, pool };
