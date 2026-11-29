const { randomUUID } = require("node:crypto");

const MAX_REQUESTS_PER_SECOND = 20;
const MAX_IN_FLIGHT_REQUESTS = 50;
const REQUEST_TIMEOUT_MS = 5000;
const allowedHosts = new Set([
  "users",
  "products",
  "orders",
  "localhost",
  "127.0.0.1",
  "::1",
  "host.docker.internal",
]);

function getServiceUrl(variable, defaultValue) {
  const value = process.env[variable] || defaultValue;
  let url;
  try {
    url = new URL(value);
  } catch {
    throw new Error(`${variable} must be a valid service URL`);
  }

  if (
    !["http:", "https:"].includes(url.protocol) ||
    !allowedHosts.has(url.hostname) ||
    url.username ||
    url.password ||
    url.pathname !== "/" ||
    url.search ||
    url.hash
  ) {
    throw new Error(
      `${variable} must use a Compose or local service host and contain no path`,
    );
  }
  return url.origin;
}

function getRequestsPerSecond() {
  const value = Number(process.env.REQUESTS_PER_SECOND || 1);
  if (
    !Number.isFinite(value) ||
    value < 0.1 ||
    value > MAX_REQUESTS_PER_SECOND
  ) {
    throw new Error(
      `REQUESTS_PER_SECOND must be between 0.1 and ${MAX_REQUESTS_PER_SECOND}`,
    );
  }
  return value;
}

async function requestJson(url, options = {}) {
  const response = await fetch(url, {
    ...options,
    headers: {
      ...(options.body ? { "Content-Type": "application/json" } : {}),
      ...options.headers,
    },
    signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
  });
  const text = await response.text();
  let body = {};

  if (text) {
    try {
      body = JSON.parse(text);
    } catch {
      throw new Error(`${url} returned an invalid response`);
    }
  }
  if (!response.ok) {
    const apiError = body.error;
    throw new Error(
      apiError
        ? `${response.status} ${apiError.code}: ${apiError.message}`
        : `${response.status} ${response.statusText}`,
    );
  }
  return body;
}

async function createUsers(usersUrl, password) {
  const runId = randomUUID().slice(0, 8);
  const users = [];

  for (let index = 1; index <= 3; index += 1) {
    const email = `traffic-${runId}-${index}@example.test`;
    await requestJson(`${usersUrl}/users/signup`, {
      method: "POST",
      body: JSON.stringify({ email, password }),
    });
    const session = await requestJson(`${usersUrl}/users/login`, {
      method: "POST",
      body: JSON.stringify({ email, password }),
    });
    users.push(session.user);
  }
  return users;
}

async function loadProducts(productsUrl) {
  const products = await requestJson(`${productsUrl}/products`);
  if (!Array.isArray(products) || products.length === 0) {
    throw new Error("The Products service returned no products");
  }

  const availableProducts = products.filter(
    (product) => Number.isInteger(product.id) && product.stock > 0,
  );
  if (availableProducts.length === 0) {
    throw new Error("The Products service has no products in stock");
  }
  return availableProducts;
}

function randomIntervalMs(requestsPerSecond) {
  return Math.max(
    1,
    -Math.log(1 - Math.random()) * (1000 / requestsPerSecond),
  );
}

function startTraffic({ ordersUrl, users, products, requestsPerSecond }) {
  let stopping = false;
  let inFlightRequests = 0;
  let timer;

  const stop = () => {
    stopping = true;
    clearTimeout(timer);
    console.log("Traffic generator stopping.");
  };
  process.once("SIGINT", stop);
  process.once("SIGTERM", stop);

  async function placeRandomOrder() {
    const user = users[Math.floor(Math.random() * users.length)];
    const product = products[Math.floor(Math.random() * products.length)];
    const order = {
      userId: user.id,
      productId: product.id,
      quantity: Math.floor(Math.random() * Math.min(product.stock, 3)) + 1,
    };
    let invalidReason = "";

    if (Math.random() < 0.05) {
      if (Math.random() < 0.5) {
        order.productId = 2147483647;
        invalidReason = "unknown product";
      } else {
        order.quantity = Number.MAX_SAFE_INTEGER;
        invalidReason = "oversized quantity";
      }
    }

    try {
      const result = await requestJson(`${ordersUrl}/orders`, {
        method: "POST",
        body: JSON.stringify(order),
      });
      console.log(
        `Order ${result.id} created for user ${user.id}, product ${order.productId}, quantity ${order.quantity}`,
      );
    } catch (error) {
      const label = invalidReason ? `Expected ${invalidReason}` : "Order failed";
      console.warn(`${label}: ${error.message}`);
    }
  }

  function scheduleNext() {
    if (stopping) return;
    timer = setTimeout(() => {
      if (inFlightRequests < MAX_IN_FLIGHT_REQUESTS) {
        inFlightRequests += 1;
        void placeRandomOrder().finally(() => {
          inFlightRequests -= 1;
        });
      } else {
        console.warn("Skipping a request because the in-flight limit was reached");
      }
      scheduleNext();
    }, randomIntervalMs(requestsPerSecond));
  }

  console.log(
    `Sending orders at an average of ${requestsPerSecond} requests per second.`,
  );
  scheduleNext();
}

async function main() {
  const usersUrl = getServiceUrl("USERS_URL", "http://users:3002");
  const productsUrl = getServiceUrl("PRODUCTS_URL", "http://products:3001");
  const ordersUrl = getServiceUrl("ORDERS_URL", "http://orders:3003");
  const requestsPerSecond = getRequestsPerSecond();
  const password = process.env.TRAFFIC_USER_PASSWORD || "";

  if (
    Buffer.byteLength(password, "utf8") < 8 ||
    Buffer.byteLength(password, "utf8") > 72
  ) {
    throw new Error("TRAFFIC_USER_PASSWORD must be between 8 and 72 bytes");
  }

  const users = await createUsers(usersUrl, password);
  const products = await loadProducts(productsUrl);
  console.log(`Created and signed in ${users.length} demo users.`);
  console.log(`Loaded ${products.length} products with available stock.`);
  startTraffic({ ordersUrl, users, products, requestsPerSecond });
}

main().catch((error) => {
  console.error(`Traffic generator failed to start: ${error.message}`);
  process.exitCode = 1;
});
