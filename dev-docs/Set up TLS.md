# Set up TLS

TLS encrypts the traffic between users and Fierabras CMMS (HTTPS). For production deployments, configure one of the
options below. With any of them, set `PUBLIC_SERVER_URL` in `.env` to the official HTTPS address (lowercase, no final
slash) and run `docker compose up -d`.

`atlas_nginx` and `atlas-cmms_default` are the real names of the NGINX container and of the network of the stack (see
[Inherited names](Differences%20from%20Atlas%20CMMS.md#10-inherited-names)). Only the internal network option has been
tested in this fork; the options that use other products (Caddy, Traefik, NGINX Proxy Manager, Cloudflare Tunnel) have
not.

## Caddy (automatic HTTPS)

Caddy provisions and renews Let's Encrypt certificates.

**Caddyfile:**
```
cmms.example.com {
    reverse_proxy atlas_nginx:80
}
```

**Run**, in the network of the stack:
```bash
docker run -d \
  --name caddy \
  --network atlas-cmms_default \
  -p 80:80 -p 443:443 \
  -v ./Caddyfile:/etc/caddy/Caddyfile \
  -v caddy_data:/data \
  caddy:2
```

---

## Traefik

Connect Traefik to the network of the stack, add these labels to the `nginx` service in `docker-compose.yml` and remove
its `ports` section (Traefik handles inbound traffic). Leave the rest of the service as it is:

```yaml
  nginx:
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.cmms.rule=Host(`cmms.example.com`)"
      - "traefik.http.routers.cmms.tls.certresolver=letsencrypt"
      - "traefik.http.routers.cmms.entrypoints=websecure"
      - "traefik.http.services.cmms.loadbalancer.server.port=80"
```

`letsencrypt` and `websecure` are the names of the certificate resolver and of the entry point in the configuration of
Traefik.

---

## NGINX Proxy Manager (GUI)

1. Deploy NGINX Proxy Manager and connect its container to the network of the stack:
   ```bash
   docker network connect atlas-cmms_default <proxy-manager-container>
   ```
2. In the admin UI, add a new proxy host:
   - Domain: `cmms.example.com`
   - Forward Hostname / IP: `atlas_nginx`
   - Forward Port: `80`
3. Enable "Block Common Exploits" and "Websockets Support".
4. Under SSL, request a new certificate with Let's Encrypt.

---

## Cloudflare Tunnel

No open inbound ports needed. The tunnel connects outbound to Cloudflare's
edge.

1. Install `cloudflared` on your host and sign in with `cloudflared tunnel login`.
2. Create a tunnel and its DNS record:
   ```bash
   cloudflared tunnel create cmms
   cloudflared tunnel route dns cmms cmms.example.com
   ```
3. Create a config file `config.yml`:
   ```yaml
   tunnel: <tunnel-id>
   credentials-file: /etc/cloudflared/<tunnel-id>.json

   ingress:
     - hostname: cmms.example.com
       service: http://atlas_nginx:80
     - service: http_status:404
   ```
4. Run the tunnel in the network of the stack. The user of the container must be able to read both files:
   ```bash
   docker run -d \
     --name cloudflared \
     --network atlas-cmms_default \
     -v ./config.yml:/etc/cloudflared/config.yml:ro \
     -v ~/.cloudflared/<tunnel-id>.json:/etc/cloudflared/<tunnel-id>.json:ro \
     cloudflare/cloudflared:latest tunnel --no-autoupdate --config /etc/cloudflared/config.yml run
   ```

Cloudflare handles TLS at the edge.

---

## Certificate of a certificate authority, in the NGINX of the stack

Use the HTTPS configuration of the repository (`docker-compose.tls.yml` and `nginx-tls.conf`) with your certificate, for
example one issued by Certbot:

1. From the folder that holds `docker-compose.yml`, copy the full chain and the private key with the names that
   `nginx-tls.conf` uses:
   ```bash
   mkdir -p certs
   cp /etc/letsencrypt/live/cmms.example.com/fullchain.pem certs/cmms.crt
   cp /etc/letsencrypt/live/cmms.example.com/privkey.pem certs/cmms.key
   ```
2. Continue with steps 3 and 4 of the next section.

After each renewal, copy both files again and run `docker compose restart nginx`.

Do not use the HTTPS block that is commented at the bottom of `nginx.conf`: it lacks the WebSocket headers of `/api/`
and the `Host` header that the downloads of `/storage/` need.

---

## Internal network with a self-signed certificate

For a server that is not published on the Internet: no public domain and no certificate authority are needed. The
existing nginx container terminates TLS; HTTP redirects to HTTPS.

1. Choose **one** official address for the system (the host name is recommended) and have everybody use it. The links
   in emails and attachments depend on it. From any other address (for example, the IP address), the live
   notifications, the exports and the imports do not work.
2. On the server, from the folder that holds `docker-compose.yml`, create the certificate with the host name and the
   IP address. It needs `openssl`, and it is valid for 825 days:
   ```bash
   bash scripts/tls/generate-self-signed-cert.sh cmms-server 192.168.1.10
   ```
   It writes `certs/cmms.crt` and `certs/cmms.key`. Git ignores `certs/`; the key never leaves the server.
3. In `.env`, set the official address (lowercase, no port, no final slash) and turn TLS on:
   ```
   PUBLIC_SERVER_URL=https://cmms-server
   COMPOSE_FILE=docker-compose.yml:docker-compose.tls.yml
   ```
   On Windows, the separator of `COMPOSE_FILE` is `;`. Without the `COMPOSE_FILE` line, a plain `docker compose up -d`
   goes back to HTTP without any warning. The ports 80 and 443 of the server must be free.
4. Start: `docker compose up -d`.
5. Install `certs/cmms.crt` (only the `.crt`) as a trusted root on each client computer. On Windows, for the current
   user (not yet tested with a browser on a client computer):
   ```
   certutil -user -addstore Root cmms.crt
   ```

To renew it, or if the server changes its name or IP address: move the old files out of `certs/`, repeat step 2, run
`docker compose restart nginx` and install the new certificate on the clients. If the name changed, update
`PUBLIC_SERVER_URL` and run `docker compose up -d`.

To go back to HTTP: remove the `COMPOSE_FILE` line, set `PUBLIC_SERVER_URL` to its HTTP value (with the port 3000) and
run `docker compose up -d`. Over plain HTTP, the exports and the imports work when users enter through the address of
`PUBLIC_SERVER_URL`. From any other address there are no live notifications, exports or imports, as with HTTPS.
