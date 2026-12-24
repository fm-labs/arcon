# Secure your install

A short checklist after the first login.

## Change the default password

**RPC → `user.change_password`**. See [Getting started](getting-started.md#4-change-the-password).

## Keep logins across restarts

Login tokens are signed with a key that's random per start unless you set one, so restarting arcon logs everyone out.
Set a fixed key:

```bash
echo "JWT_SECRET_KEY=$(openssl rand -hex 32)" | sudo tee -a /etc/arcon/docker.env
```

Re-run `install.sh` to apply.

## Use your own TLS certificate

arcon serves HTTPS on port 3443 with a self-signed certificate. To use your own, mount it in `/etc/arcon/install.env`:

```bash
ARCON_DOCKER_EXTRA_VOLUMES="-v /etc/arcon/tls/fullchain.pem:/etc/nginx/ssl/cert.pem:ro -v /etc/arcon/tls/privkey.pem:/etc/nginx/ssl/key.pem:ro"
```

Re-run `install.sh`. Then close port 3080 in your firewall or put arcon behind your own reverse proxy.

## Keep config read-only

Only set `ARCON_API_CONF_ARCON_WRITABLE=1` / `ARCON_API_CONF_SSH_WRITABLE=1` while you edit config in the UI, then remove
them again.

## Protect API keys

`ARCON_API_KEY` gives full API access to a node. Use a long random value and only reach nodes over HTTPS.

## Back up

Everything arcon stores is in the `arcon-data` volume (`/arcon`): config, users, inventory and stack working dirs.
Back it up like any Docker volume.
