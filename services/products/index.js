require("dotenv").config();

const express = require("express");
const { Pool } = require("pg");
const promClient = require("prom-client");

const app = express();
const metricsRegistry = new promClient.Registry();
const requestCounter = new promClient.Counter({
  name: "products_http_requests_total",
  help: "Total number of HTTP requests handled by the products service",
  labelNames: ["method", "route", "status_code"],
  registers: [metricsRegistry],
});
const requestDuration = new promClient.Histogram({
  name: "products_http_request_duration_seconds",
  help: "HTTP request duration in seconds for the products service",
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

const databasePort = Number(process.env.DB_PORT);
if (!Number.isInteger(databasePort) || databasePort < 1 || databasePort > 65535) {
  throw new Error("DB_PORT must be an integer between 1 and 65535");
}

const servicePort = Number(process.env.PORT || 3001);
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

function serializeProduct(product) {
  return { ...product, price: Number(product.price) };
}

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

app.get("/health", async (req, res, next) => {
  try {
    await pool.query("SELECT 1");
    res.json({ status: "ok", database: "connected" });
  } catch (error) {
    console.error("Products service health check failed:", error);
    res.status(503).json({
      status: "unavailable",
      error: { code: "DATABASE_UNAVAILABLE", message: "Database connection is unavailable" },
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

app.get("/products", async (req, res, next) => {
  try {
    const result = await pool.query(
      "SELECT id, name, price, stock FROM products ORDER BY id",
    );
    res.json(result.rows.map(serializeProduct));
  } catch (error) {
    next(error);
  }
});

app.get("/products/:id", async (req, res, next) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id < 1) {
    return res.status(400).json({
      error: { code: "INVALID_PRODUCT_ID", message: "id must be a positive integer" },
    });
  }

  try {
    const result = await pool.query(
      "SELECT id, name, price, stock FROM products WHERE id = $1",
      [id],
    );
    if (result.rowCount === 0) {
      return res.status(404).json({
        error: { code: "PRODUCT_NOT_FOUND", message: `Product ${id} was not found` },
      });
    }
    return res.json(serializeProduct(result.rows[0]));
  } catch (error) {
    return next(error);
  }
});

app.post("/products", async (req, res, next) => {
  const { name, price, stock } = req.body || {};
  const errors = [];

  if (typeof name !== "string" || name.trim().length === 0 || name.trim().length > 255) {
    errors.push("name must be a non-empty string of at most 255 characters");
  }
  if (
    typeof price !== "number" ||
    !Number.isFinite(price) ||
    price < 0 ||
    price > 99999999.99
  ) {
    errors.push("price must be a number between 0 and 99999999.99");
  }
  if (!Number.isInteger(stock) || stock < 0) {
    errors.push("stock must be a non-negative integer");
  }

  if (errors.length > 0) {
    return res.status(400).json({
      error: { code: "VALIDATION_ERROR", message: "Invalid product data", details: errors },
    });
  }

  try {
    const result = await pool.query(
      `INSERT INTO products (name, price, stock)
       VALUES ($1, $2, $3)
       RETURNING id, name, price, stock`,
      [name.trim(), price, stock],
    );
    return res.status(201).json(serializeProduct(result.rows[0]));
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
  if (error.code === "23505") {
    return res.status(409).json({
      error: { code: "PRODUCT_NAME_EXISTS", message: "A product with that name already exists" },
    });
  }

  console.error("Products service request failed:", error);
  return res.status(500).json({
    error: { code: "INTERNAL_SERVER_ERROR", message: "An unexpected server error occurred" },
  });
});

async function initializeDatabase() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS products (
      id SERIAL PRIMARY KEY,
      name VARCHAR(255) NOT NULL UNIQUE,
      price NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
      stock INTEGER NOT NULL CHECK (stock >= 0)
    )
  `);

  const sampleProducts = [
    ["Wireless Mouse", 24.99, 50],
    ["Mechanical Keyboard", 79.99, 30],
    ["USB-C Hub", 39.5, 25],
    ["Laptop Stand", 32, 40],
    ["Noise-Cancelling Headphones", 129.99, 15],
  ];

  await pool.query(
    `INSERT INTO products (name, price, stock)
     VALUES
       ($1, $2, $3),
       ($4, $5, $6),
       ($7, $8, $9),
       ($10, $11, $12),
       ($13, $14, $15)
     ON CONFLICT (name) DO NOTHING`,
    sampleProducts.flat(),
  );
}

async function start() {
  await initializeDatabase();
  const server = app.listen(servicePort, () => {
    console.log(`Products service listening on port ${servicePort}`);
  });

  const shutdown = () => {
    server.close(async (error) => {
      if (error) {
        console.error("Failed to close products service:", error);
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
    console.error("Failed to start products service:", error);
    await pool.end();
    process.exitCode = 1;
  });
}

module.exports = { app, initializeDatabase, pool };
