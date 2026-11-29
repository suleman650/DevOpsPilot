require("dotenv").config();

const bcrypt = require("bcrypt");
const express = require("express");
const jwt = require("jsonwebtoken");
const { Pool } = require("pg");
const promClient = require("prom-client");

const app = express();
const metricsRegistry = new promClient.Registry();
const requestCounter = new promClient.Counter({
  name: "users_http_requests_total",
  help: "Total number of HTTP requests handled by the users service",
  labelNames: ["method", "route", "status_code"],
  registers: [metricsRegistry],
});
const requestDuration = new promClient.Histogram({
  name: "users_http_request_duration_seconds",
  help: "HTTP request duration in seconds for the users service",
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

if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) {
  throw new Error("JWT_SECRET must be set to at least 32 characters");
}

const databasePort = Number(process.env.DB_PORT);
if (!Number.isInteger(databasePort) || databasePort < 1 || databasePort > 65535) {
  throw new Error("DB_PORT must be an integer between 1 and 65535");
}

const servicePort = Number(process.env.PORT || 3002);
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

app.get("/health", (req, res) => {
  res.json({ status: "ok" });
});

app.get("/metrics", async (req, res, next) => {
  try {
    res.set("Content-Type", metricsRegistry.contentType);
    res.end(await metricsRegistry.metrics());
  } catch (error) {
    next(error);
  }
});

app.post("/users/signup", async (req, res, next) => {
  const { email, password, role = "viewer" } = req.body || {};
  const normalizedEmail = typeof email === "string" ? email.trim().toLowerCase() : "";
  const errors = [];

  if (
    normalizedEmail.length > 254 ||
    !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalizedEmail)
  ) {
    errors.push("email must be a valid email address of at most 254 characters");
  }
  if (typeof password !== "string" || Buffer.byteLength(password, "utf8") < 8) {
    errors.push("password must be at least 8 bytes");
  } else if (Buffer.byteLength(password, "utf8") > 72) {
    errors.push("password must be at most 72 bytes");
  }
  if (role !== "viewer") {
    errors.push("role must be viewer; admins must be assigned by an administrator");
  }

  if (errors.length > 0) {
    return res.status(400).json({
      error: { code: "VALIDATION_ERROR", message: "Invalid signup data", details: errors },
    });
  }

  try {
    const passwordHash = await bcrypt.hash(password, 12);
    const result = await pool.query(
      `INSERT INTO users (email, password_hash, role)
       VALUES ($1, $2, $3)
       RETURNING id, email, role`,
      [normalizedEmail, passwordHash, role],
    );
    return res.status(201).json({ user: result.rows[0] });
  } catch (error) {
    return next(error);
  }
});

app.post("/users/login", async (req, res, next) => {
  const { email, password } = req.body || {};
  if (typeof email !== "string" || typeof password !== "string") {
    return res.status(400).json({
      error: {
        code: "VALIDATION_ERROR",
        message: "email and password are required",
      },
    });
  }

  try {
    const result = await pool.query(
      "SELECT id, email, password_hash, role FROM users WHERE email = $1",
      [email.trim().toLowerCase()],
    );
    const user = result.rows[0];
    if (!user || !(await bcrypt.compare(password, user.password_hash))) {
      return res.status(401).json({
        error: { code: "INVALID_CREDENTIALS", message: "Email or password is incorrect" },
      });
    }

    const token = jwt.sign(
      { sub: String(user.id) },
      process.env.JWT_SECRET,
      { algorithm: "HS256", expiresIn: "1h" },
    );
    return res.json({
      token,
      user: { id: user.id, email: user.email, role: user.role },
    });
  } catch (error) {
    return next(error);
  }
});

app.get("/users/me", async (req, res, next) => {
  const authorization = req.get("authorization") || "";
  const match = /^Bearer\s+(\S+)$/i.exec(authorization);
  if (!match) {
    return res.status(401).json({
      error: { code: "UNAUTHORIZED", message: "A Bearer token is required" },
    });
  }

  let payload;
  try {
    payload = jwt.verify(match[1], process.env.JWT_SECRET, {
      algorithms: ["HS256"],
    });
  } catch (error) {
    return res.status(401).json({
      error: { code: "INVALID_TOKEN", message: "The Bearer token is invalid or expired" },
    });
  }

  if (
    typeof payload !== "object" ||
    payload === null ||
    typeof payload.sub !== "string" ||
    !/^[1-9]\d*$/.test(payload.sub)
  ) {
    return res.status(401).json({
      error: { code: "INVALID_TOKEN", message: "The Bearer token is invalid or expired" },
    });
  }

  try {
    const result = await pool.query(
      "SELECT id, email, role FROM users WHERE id = $1",
      [payload.sub],
    );
    if (result.rowCount === 0) {
      return res.status(401).json({
        error: { code: "INVALID_TOKEN", message: "The token user no longer exists" },
      });
    }
    return res.json({ user: result.rows[0] });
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
      error: { code: "EMAIL_EXISTS", message: "An account with that email already exists" },
    });
  }

  console.error("Users service request failed:", error);
  return res.status(500).json({
    error: { code: "INTERNAL_SERVER_ERROR", message: "An unexpected server error occurred" },
  });
});

async function initializeDatabase() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id SERIAL PRIMARY KEY,
      email VARCHAR(254) NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      role VARCHAR(16) NOT NULL DEFAULT 'viewer' CHECK (role IN ('admin', 'viewer'))
    )
  `);
  await pool.query(`
    ALTER TABLE users
    ADD COLUMN IF NOT EXISTS role VARCHAR(16) NOT NULL DEFAULT 'viewer'
  `);
}

async function start() {
  await initializeDatabase();
  const server = app.listen(servicePort, () => {
    console.log(`Users service listening on port ${servicePort}`);
  });

  const shutdown = () => {
    server.close(async (error) => {
      if (error) {
        console.error("Failed to close users service:", error);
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
    console.error("Failed to start users service:", error);
    await pool.end();
    process.exitCode = 1;
  });
}

module.exports = { app, initializeDatabase, pool };
