# Runtime and configuration

## Container image

`Dockerfile` builds in three stages:

1. **ui-builder** (node alpine): `pnpm install` and `pnpm run build` in `ui/`.
2. **app-builder** (python alpine): installs Python deps with `uv sync --no-dev --locked` and copies `src/`.
3. **final** (python alpine): installs docker-cli, compose, buildx, git, openssh, nginx, supervisor, aws-cli;
   copies `/app` from app-builder, the built UI to `/app/ui`, and `container/bin/*` and `scripts/*` to
   `/app/bin` (on `PATH`). Scripts stay outside the data volume, so image updates replace them.

The container runs as user `app` (uid/gid 33333). `install.sh` adds the docker socket's group with `--group-add`
so `app` can use the mounted socket.

| Port | Served by |
|---|---|
| 3080 | nginx, HTTP |
| 3443 | nginx, HTTPS (self-signed cert unless you mount one) |
| 5000 | uvicorn, internal only |
| 5001 | MCP server, internal only (nginx proxies `/mcp` to it) |

## Processes

`entrypoint supervisor` starts supervisord. Each program calls `entrypoint <name>`:

| Program | Autostart | What it runs |
|---|---|---|
| `api` | yes | `uvicorn server:app` on `0.0.0.0:5000` |
| `nginx` | yes | Creates a self-signed cert and dhparam in `$ARCON_CONFIG_DIR/ssl` on first start, then nginx |
| `ssh-agent` | yes | ssh-agent at `/ssh-agent/agent.sock`, loads keys with `ssh-add-all`, then keeps it alive |
| `mcp-server` | yes | `src/mcp_server.py` with streamable HTTP on `0.0.0.0:5001`, path `/mcp` (experimental) |
| `redis`, `celery-worker`, `celery-flower`, `scan` | no | Not used by default |

The healthcheck calls `GET /api/health` on port 3080.

`entrypoint` also exports `SSH_AUTH_SOCK`, and sets `GIT_SSH_COMMAND` and `DOCKER_SSH_COMMAND` to
`ssh -F $SSH_CONFIG` (default `/home/arcon/.ssh/config`), so git and docker over SSH use the same keys and config.

## Directories

| Path | Env var | Default (image) | Contents |
|---|---|---|---|
| Data | `ARCON_HOME` | `/arcon` | Everything persistent (mounted as a volume, `arcon_data` by default) |
| Data on host | `ARCON_HOST_HOME` | `$DOCKER_HOME/volumes/$ARCON_DATA_VOLUME/_data` | Where `ARCON_HOME` lives **on the host**. Needed for bind mounts arcon starts (e.g. `arcon-traefik-start.sh`). `DOCKER_HOME` defaults to `/var/lib/docker`, `ARCON_DATA_VOLUME` to `arcon_data`. Set it when the data is a bind mount or the volume has another name |
| Config | `ARCON_CONFIG_DIR` | `/arcon/etc` | `arcon.conf.json`, `users.json`, `ssh_config`, `ssl/`, `ssh_keys/`, `apps/` (app specs), `inventory/` (user types), `inventory.toml` |
| Inventory | | `$ARCON_HOME/inventory` | Stored items |
| App specs | | `$ARCON_CONFIG_DIR/apps/<id>.yaml` | One spec per app (see [Apps](apps.md)) |
| Apps | | `$ARCON_HOME/apps/<id>` | Project folder of each app (and of each obsolete app stack) |
| Repo cache | | `$ARCON_HOME/cache/repos` | Git checkouts of stack repositories |
| Bin | `ARCON_BIN_DIR` | `/app/bin` (local: `./scripts`) | Helper scripts used by tools (`arcon-docker-volume-*.sh`, `arcon-traefik-*.sh`) |
| Tools | | `/etc/arcon/tools`, `$ARCON_HOME/tools` | Tool definitions (`*.json`), see [API](api.md#tools) |
| Backups | `ARCON_BACKUP_DIR` | `/tmp/backup` | Volume backup target. It's passed to docker, so it's a path **on the host** |
| UI | `ARCON_UI_HTML_DIR` | `/app/ui` | Built UI |

Running locally without the env vars, `ARCON_HOME` defaults to `/arcon` too, so set `ARCON_HOME` in `.env.local`
for development.

`arcon.config.get_arcon_real_path(path)` maps a path under `ARCON_HOME` to its host path under `ARCON_HOST_HOME`
(and raises `ValueError` for paths outside `ARCON_HOME`).

## Config file

`arcon.config.load_config()` reads `arcon.conf.json` from `/etc/arcon` and then `$ARCON_HOME/etc`, and deep-merges them
(later wins). It's read once at import; changes need a restart.

```json
{
  "environment": { "ARCON_API_KEY": "a-long-random-key" },
  "docker_hosts": { "localhost": { "url": "unix:///var/run/docker.sock" } }
}
```

- `environment`: values here take precedence over real env vars for settings read with `get_env_var()`.
- `docker_hosts`: see [Container hosts](container-hosts.md).

`.env` and `.env.local` in the working dir are loaded with `python-dotenv` before anything else.

## Settings

| Variable | Default | Purpose |
|---|---|---|
| `ARCON_DEV_MODE` | `false` | Enables `/docs`, `/redoc` and `/api/openapi.json` |
| `ARCON_API_KEY` | none | Enables `x-api-key` auth (must be more than 8 chars). Used by nodes |
| `JWT_SECRET_KEY` | random per start | Signs login tokens. Unset means a restart logs everyone out |
| `INVENTORY_STORAGE` | `directory` | `directory`, `file` or `sqlite` |
| `INVENTORY_USER_CODE` | `false` | Load Python modules of user item types |
| `ARCON_API_CONF_ARCON_WRITABLE` | unset | `1` allows editing `arcon.conf.json` from the Settings page |
| `ARCON_API_CONF_SSH_WRITABLE` | unset | `1` allows editing `ssh_config` from the Settings page |
| `ARCON_CORS_ENABLED` / `ARCON_CORS_ALLOWED_ORIGINS` | `true` / `*` | CORS middleware on the API |
| `ARCON_NODE_PROXY_ENABLED` | `false` | Forward requests with an `x-arcon-node` header to that node. While off, they return `404` (see [Node proxy](container-hosts.md#node-proxy-experimental)) |
| `ARCON_MCP_ENABLED` | `true` | MCP server accepts tokens. `false` denies every request |
| `ARCON_MCP_TOKEN` | random per start | Bearer token for the MCP server. With `ARCON_DEV_MODE`, any token starting with `dev-` works |
| `MCP_TRANSPORT`, `MCP_HOST`, `MCP_PORT`, `MCP_PATH` | `stdio`, `127.0.0.1`, `5001`, `/mcp` | MCP server; the entrypoint's `mcp-server-http` sets `streamable-http` on `0.0.0.0` |
| `DOCKER_HOST` | `unix:///var/run/docker.sock` | Target of app stack deploys. Apps ignore it and use the local socket |

The `*_WRITABLE` flags are read from the real process env only, so `arcon.conf.json` can't grant itself write access.

## Users

Users live in `$ARCON_CONFIG_DIR/users.json`, one `username:bcrypt-hash` per line (`arcon/users.py`). On first start the
`operator` user is created and its password is printed to the log once.
