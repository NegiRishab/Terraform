# Deployment configuration

These Compose files run the existing published DevSync images. They do not build images and do not change application source code.

- `application/`: backend, frontend, chat and migration.
- `database/`: MongoDB and Redis on the dedicated database EC2.

Use the matching `.env.example` only as a template. Never commit real `.env` files. Validate with `docker compose config` before deployment.
