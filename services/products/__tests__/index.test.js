process.env.DB_HOST = "127.0.0.1";
process.env.DB_PORT = "5432";
process.env.DB_NAME = "products_test";
process.env.DB_USER = "products_test";
process.env.DB_PASSWORD = "products_test";
process.env.CORS_ORIGIN = "http://localhost:8081";

const request = require("supertest");
const { app, pool } = require("../index");

afterEach(() => {
  jest.restoreAllMocks();
});

describe("Products service endpoints", () => {
  test("OPTIONS preflight allows the storefront origin", async () => {
    const response = await request(app)
      .options("/products")
      .set("Origin", "http://localhost:8081")
      .set("Access-Control-Request-Method", "GET");

    expect(response.status).toBe(204);
    expect(response.headers["access-control-allow-origin"]).toBe(
      "http://localhost:8081",
    );
    expect(response.headers["access-control-allow-methods"]).toContain("GET");
  });

  test("GET /health reports database connectivity", async () => {
    jest.spyOn(pool, "query").mockResolvedValue({ rows: [{ "?column?": 1 }] });

    const response = await request(app).get("/health");

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: "ok", database: "connected" });
  });

  test("GET /products returns products with numeric prices", async () => {
    jest.spyOn(pool, "query").mockResolvedValue({
      rows: [{ id: 3, name: "Desk lamp", price: "29.99", stock: 8 }],
      rowCount: 1,
    });

    const response = await request(app).get("/products");

    expect(response.status).toBe(200);
    expect(response.body).toEqual([
      { id: 3, name: "Desk lamp", price: 29.99, stock: 8 },
    ]);
  });

  test("GET /products/:id returns one product", async () => {
    jest.spyOn(pool, "query").mockResolvedValue({
      rows: [{ id: 3, name: "Desk lamp", price: "29.99", stock: 8 }],
      rowCount: 1,
    });

    const response = await request(app).get("/products/3");

    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      id: 3,
      name: "Desk lamp",
      price: 29.99,
      stock: 8,
    });
    expect(pool.query).toHaveBeenCalledWith(
      expect.stringContaining("WHERE id = $1"),
      [3],
    );
  });
});
