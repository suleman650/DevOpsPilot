process.env.DB_HOST = "127.0.0.1";
process.env.DB_PORT = "5432";
process.env.DB_NAME = "users_test";
process.env.DB_USER = "users_test";
process.env.DB_PASSWORD = "users_test";
process.env.JWT_SECRET = "test-only-jwt-secret-at-least-32-characters";
process.env.CORS_ORIGIN = "http://localhost:8081";

const request = require("supertest");
const bcrypt = require("bcrypt");
const { app, pool } = require("../index");

afterEach(() => {
  jest.restoreAllMocks();
});

describe("Users service endpoints", () => {
  test("OPTIONS preflight allows storefront JSON requests", async () => {
    const response = await request(app)
      .options("/users/login")
      .set("Origin", "http://localhost:8081")
      .set("Access-Control-Request-Method", "POST")
      .set("Access-Control-Request-Headers", "content-type");

    expect(response.status).toBe(204);
    expect(response.headers["access-control-allow-origin"]).toBe(
      "http://localhost:8081",
    );
    expect(response.headers["access-control-allow-headers"]).toContain(
      "Content-Type",
    );
  });

  test("GET /health reports that the service is running", async () => {
    const response = await request(app).get("/health");

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: "ok" });
  });

  test("POST /users/signup creates an account using the database", async () => {
    jest.spyOn(bcrypt, "hash").mockResolvedValue("hashed-password");
    jest.spyOn(pool, "query").mockResolvedValue({
      rows: [{ id: 7, email: "viewer@example.com", role: "viewer" }],
      rowCount: 1,
    });

    const response = await request(app)
      .post("/users/signup")
      .send({ email: "Viewer@Example.com", password: "correct-horse-battery" });

    expect(response.status).toBe(201);
    expect(response.body.user).toEqual({
      id: 7,
      email: "viewer@example.com",
      role: "viewer",
    });
    expect(pool.query).toHaveBeenCalledWith(
      expect.stringContaining("INSERT INTO users"),
      ["viewer@example.com", "hashed-password", "viewer"],
    );
  });

  test("POST /users/login returns a JWT for valid credentials", async () => {
    jest.spyOn(pool, "query").mockResolvedValue({
      rows: [{
        id: 7,
        email: "viewer@example.com",
        password_hash: "hashed-password",
        role: "viewer",
      }],
      rowCount: 1,
    });
    jest.spyOn(bcrypt, "compare").mockResolvedValue(true);

    const response = await request(app)
      .post("/users/login")
      .send({ email: "viewer@example.com", password: "correct-horse-battery" });

    expect(response.status).toBe(200);
    expect(response.body.token).toEqual(expect.any(String));
    expect(response.body.user).toEqual({
      id: 7,
      email: "viewer@example.com",
      role: "viewer",
    });
  });
});
