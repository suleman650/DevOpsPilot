process.env.DB_HOST = "127.0.0.1";
process.env.DB_PORT = "5432";
process.env.DB_NAME = "orders_test";
process.env.DB_USER = "orders_test";
process.env.DB_PASSWORD = "orders_test";
process.env.PRODUCTS_URL = "http://127.0.0.1:3001";
process.env.CORS_ORIGIN = "http://localhost:8081";

const request = require("supertest");
const { app, pool } = require("../index");

afterEach(() => {
  jest.restoreAllMocks();
});

describe("Orders service endpoints", () => {
  test("OPTIONS preflight allows storefront order requests", async () => {
    const response = await request(app)
      .options("/orders")
      .set("Origin", "http://localhost:8081")
      .set("Access-Control-Request-Method", "POST")
      .set("Access-Control-Request-Headers", "content-type");

    expect(response.status).toBe(204);
    expect(response.headers["access-control-allow-origin"]).toBe(
      "http://localhost:8081",
    );
    expect(response.headers["access-control-allow-methods"]).toContain("POST");
  });

  test("GET /health reports database connectivity", async () => {
    jest.spyOn(pool, "query").mockResolvedValue({ rows: [{ "?column?": 1 }] });

    const response = await request(app).get("/health");

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: "ok", database: "connected" });
  });

  test("GET /orders returns stored orders", async () => {
    jest.spyOn(pool, "query").mockResolvedValue({
      rows: [{
        id: 5,
        user_id: 2,
        product_id: 3,
        quantity: 2,
        unit_price: "29.99",
        total_price: "59.98",
        created_at: "2026-01-02T03:04:05.000Z",
      }],
      rowCount: 1,
    });

    const response = await request(app).get("/orders");

    expect(response.status).toBe(200);
    expect(response.body).toHaveLength(1);
    expect(response.body[0]).toMatchObject({
      id: 5,
      user_id: 2,
      product_id: 3,
      quantity: 2,
      unit_price: "29.99",
      total_price: "59.98",
    });
  });

  test("GET /orders/:id returns one order", async () => {
    jest.spyOn(pool, "query").mockResolvedValue({
      rows: [{
        id: 5,
        user_id: 2,
        product_id: 3,
        quantity: 2,
        unit_price: "29.99",
        total_price: "59.98",
        created_at: "2026-01-02T03:04:05.000Z",
      }],
      rowCount: 1,
    });

    const response = await request(app).get("/orders/5");

    expect(response.status).toBe(200);
    expect(response.body).toMatchObject({
      id: 5,
      user_id: 2,
      product_id: 3,
      quantity: 2,
      unit_price: "29.99",
      total_price: "59.98",
    });
    expect(pool.query).toHaveBeenCalledWith(
      expect.stringContaining("WHERE id = $1"),
      [5],
    );
  });
});
