# DevOpsPilot Project Context

DevOpsPilot is a final-year project: an end-to-end DevOps platform that deploys a
microservices application through CI/CD, containers, Kubernetes, infrastructure
automation, and monitoring.

## Application Architecture

- Microservices: Users, Products, and Orders
- Database: PostgreSQL
- CI/CD: GitHub Actions
- Containerization: Docker
- Local Kubernetes: Minikube
- Infrastructure as Code: Terraform
- Observability: Prometheus, Grafana, and Loki
- Mobile monitoring client: Flutter
- Monitoring features: service status, logs, metrics, Retry, and Rollback

## Required Technology Choices

- Write backend services with Node.js and Express.
- Use the `pg` library to connect services to PostgreSQL.
- Keep implementation simple and beginner-friendly.
- Add short comments only where they clarify non-obvious behavior.

## Configuration Rules

- Read database host, database name, database user, database passwords, JWT
  secret, ports, and all other environment-specific configuration from environment
  variables.
- Never hardcode passwords, JWT secrets, database hosts, ports, or other
  environment-specific values in source code.
- Provide a documented example environment file and sensible variable names
  for each service where configuration is introduced.

## Service Requirements

Every Node.js/Express service must expose:

- `GET /health` for service health checks
- `GET /metrics` for Prometheus metrics using `prom-client`

Health and metrics endpoints must not depend on service credentials or secrets
and must remain available for monitoring.

## Instructions for Future Work

Read this file before every task. Follow the project architecture and rules above
before making code changes, choosing tools or libraries, or writing configuration.
