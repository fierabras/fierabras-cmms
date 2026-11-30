# Change the port

In the Docker Compose stack of Fierabras CMMS, all the traffic enters through one port of the NGINX container. The other
services (web application, API, MinIO, PostgreSQL) are not published on the host.

| Service | Default port | Description |
|---------|--------------|-------------|
| nginx   | 3000         | Entry point |

## How to change it

Example: from 3000 to 8080.

1. In `docker-compose.yml`, change the **host port** of the `nginx` service (`host:container`), from

   ```yaml
     nginx:
       ports:
         - "3000:80"
   ```
   to
   ```yaml
     nginx:
       ports:
         - "8080:80"
   ```
   `docker-compose.yml` is a versioned file: keep this change when you update the source.

2. In `.env`, change the port of `PUBLIC_SERVER_URL` too:

   ```
   PUBLIC_SERVER_URL=http://localhost:8080
   ```
   The server takes from it the only address from which it accepts the WebSocket, the links in emails and the addresses
   of the attached files. If it keeps the old port, there are no live notifications, exports or imports, and those links
   do not open. With single sign-on, change the authorized addresses in the provider too.

3. Apply the changes:

   ```bash
   docker compose up -d
   ```

   Then open `http://localhost:8080`.

## Notes

- The new port must be free on the host.
- If a proxy such as Traefik or Caddy uses the host port, change it there too. `PUBLIC_SERVER_URL` is then the address
  that users enter, not the internal port.
- HTTPS uses the ports 80 and 443: see [Set up TLS](Set%20up%20TLS.md).
