# Ports and networking

[← Back to the index](../README.md)

## Which port do I need?

In `127.0.0.1:8080:8000`, the first part is the host address, **8080**
is the port on the server and **8000** is the port inside the container.
The app should listen on `0.0.0.0:8000` **inside** the container. Choose
who can connect using the **host** address.

| Host setting | Who can connect? |
|---|---|
| No `ports:` section | Other services on the same Compose network can use the internal port. Best for databases. |
| `"127.0.0.1:8080:8000"` | Local clients on this server, including other users. Good for testing. |
| `"8080:8000"` | All host interfaces by default. Access from elsewhere depends on the network firewall. |

Choose a free host port of 1024 or higher on IIG. Use `ss -tln` if you
see “address already in use”. Container ports can be lower.

## From local testing to a public service

```text
Browser → IIG reverse proxy → your service (host port → container port)
```

1. Try the [Python example](../examples/python-postgres/README.md). On
   the server, run `curl -i http://127.0.0.1:8080/`. Look for HTTP 200.
2. For a real deployment, disable debug mode and protect private pages
   with authentication **before** making the service reachable.
3. Keep `BIND_IP=127.0.0.1` while testing. When you request a public
   route, give IIG your server and host port. IIG will confirm the
   firewall and proxy setup and tell you which `BIND_IP` (for example
   `127.0.0.1` or `0.0.0.0`) to use on that server.
4. In either web example, set `BIND_IP` in `.env` to the address agreed
   with IIG, then run `docker compose up -d --wait` and check
   `docker compose ps`.
5. Check the public HTTPS address through the proxy. Tell IIG before
   changing or releasing a routed port so a later project doesn't receive
   requests intended for yours.

The IIG firewall is intended to restrict external access to the proxy.
A published port can still be reachable directly by other users on the
machine. Never rely solely on proxy authentication for a reachable backend.
Keep database, cache and queue ports unpublished, including 5432, 3306 and 6379.
The [working Compose file](../examples/python-postgres/compose.yaml) connects
to the database as `db`, using separate login settings.

## Client IP addresses

An app might see the proxy address or a rootless networking address.
A direct client can send its own `X-Forwarded-For` header. **Don't trust it
by default** for logging identities, access decisions or rate limits.
Ask IIG which proxy addresses and header handling are guaranteed, and
configure only those trusted hops. If direct and proxied requests look
the same, enforce those controls at the proxy and secure the direct path.
[How forwarded headers work](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/X-Forwarded-For)
