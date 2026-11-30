# Fierabras CMMS API

REST backend of the web application: Java 17, Spring Boot 3, Maven, Liquibase and PostgreSQL. To install the whole
system, use Docker Compose: see [Install and run](../README.MD#install-and-run).

## Run it without Docker Compose

You need JDK 17, Maven and an empty PostgreSQL 16 database. The PostgreSQL of the stack is not published on the host, so
it cannot be used. The schema is created at startup.

Set these environment variables; the configuration file
[application.yml](src/main/resources/application.yml) has no default for them:

| Variable | Value |
|---|---|
| `DB_URL` | Host, port and database, for example `localhost:5432/cmms` |
| `DB_USER`, `DB_PWD` | Database user and password |
| `JWT_SECRET_KEY` | Generate with `openssl rand -base64 32` |
| `PUBLIC_API_URL` | `http://localhost:8080` |
| `PUBLIC_FRONT_URL` | `http://localhost:3000`. The only address from which CORS and the WebSocket are accepted |
| `MAIL_RECIPIENTS` | It can be empty |
| `STORAGE_TYPE` | `MINIO`. Uploading files also needs `MINIO_ENDPOINT`, `MINIO_BUCKET`, `MINIO_ACCESS_KEY`, `MINIO_SECRET_KEY` and `PUBLIC_MINIO_ENDPOINT` |

The optional ones are in [Environment variables](../README.MD#environment-variables); in `docker-compose.yml`, some have
another name in `.env`.

```shell
mvn spring-boot:run
```

On Windows, without Maven installed: `.\mvnw.cmd spring-boot:run`. The API listens on port 8080.

## Tests

See [Run tests](../dev-docs/Run%20tests.md).

## Contributing

See [CONTRIBUTING](CONTRIBUTING.md).
