# App specification

An app is a docker compose project that arcon manages. You write the `compose.yaml` (or upload it in a
[bundle](#bundles) with extra files); the app spec adds what changes per install: volumes, networks, routing and environment variables. arcon turns the spec into compose
override files every time you save.

Create and edit apps under **Admin → Apps**, or with the CLI (see [CLI](#cli)).
For a walkthrough, see [Deploy an app](guides/deploy-app.md).

## Files

| File | Written by | Contents |
|---|---|---|
| `$ARCON_CONFIG_DIR/apps/<id>.yaml` | you (editor, CLI, API) | The app spec |
| `$ARCON_HOME/apps/<id>/compose.yaml` | you | The compose file |
| `$ARCON_HOME/apps/<id>/...` | you (bundle) | Extra files from a [bundle](#bundles), e.g. configs |
| `$ARCON_HOME/apps/<id>/compose.override.yaml` | arcon, on save | Volumes and networks from the spec |
| `$ARCON_HOME/apps/<id>/compose.traefik.yaml` | arcon, on save | Routing from the spec |

Don't edit the two generated files; they're overwritten on every save. `docker compose` gets all three
compose files, in the order above.

## Spec

```yaml
# $ARCON_CONFIG_DIR/apps/wordpress.yaml
id: wordpress
type: compose
title: WordPress
description: Blog with a MySQL database
stackfile: compose.yaml
volumes:
  - volume_name: wp-data
    container_path: /var/www/html
    bind: true
    host_path: ./data/wp
  - volume_name: db-data
    container_path: /var/lib/mysql
networks:
  - network_name: backend
    external: true
routing:
  - service_name: wordpress
    service_port: 80
    mode: https
    domain_names: [blog.example.com, www.blog.example.com]
environment:
  WORDPRESS_DB_PASSWORD: supersecret
```

| Field | Notes |
|---|---|
| `id` | Lowercase letters, digits, `-` and `_`, up to 63 chars. Also the compose project name and the folder name. `new` is reserved. Taken from the file name; it can't be changed |
| `type` | `compose`. (`container` is reserved for single-container apps, not supported yet) |
| `title`, `description` | Shown in the UI |
| `stackfile` | Compose file name in the app folder: `compose.yaml`, or the one found in a [bundle](#bundles) |
| `volumes` | See [Volumes](#volumes) |
| `networks` | See [Networks](#networks) |
| `routing` | See [Routing](#routing) |
| `environment` | See [Environment](#environment) |

## Volumes

Each entry replaces a volume of the compose file with a named volume or a host folder.

| Field | Notes |
|---|---|
| `volume_name` | Name of the volume as used in `compose.yaml` (`wp-data` in `wp-data:/var/www/html`) |
| `container_path` | Absolute path in the container |
| `bind` | `true` mounts a host folder instead of a named volume |
| `host_path` | Host folder, required with `bind`. A relative path is relative to the app folder. Missing folders are created |

- Every service that mounts `volume_name` gets the spec's mount instead. A read-only (`:ro`) mount stays
  read-only.
- If no service mounts it and the compose file has only one service, the volume is added to that service.
  Otherwise it's skipped with a warning.
- Named volumes are declared at the top level for you.

## Networks

| Field | Notes |
|---|---|
| `network_name` | Network name |
| `external` | `true` for a network that already exists on the Docker host. Compose won't create or remove it |

Every service joins every spec network and keeps its own networks (including `default`). Services with
`network_mode` are skipped with a warning.

## Routing

Routes serve a service port on one or more domains through [Traefik](https://traefik.io).

| Field | Notes |
|---|---|
| `service_name` | Service in `compose.yaml` |
| `container_port` | Port the service listens on inside the container (1-65535) |
| `mode` | `http`, `https` or `http+https` |
| `domain_names` | One or more host names. Lowercased; wildcards aren't supported |

arcon assumes Traefik is already running with:

- the external Docker network `traefik-ssl`,
- entrypoints `web` (HTTP) and `websecure` (HTTPS),
- a certificate resolver named `le` (used for HTTPS).

The routed service gets the Traefik labels and joins `traefik-ssl`. Each service and port can have one route;
put all its domains in that route. A route to a service that doesn't exist, or that uses `network_mode`, is
skipped with a warning.

## Environment

Name-value pairs passed to `docker compose` when it runs, so `${NAME}` in `compose.yaml` is filled in.
They are not written to the compose files.

- Names: letters, digits and `_`, not starting with a digit.
- `DOCKER_HOST`, `COMPOSE_PROJECT_DIRECTORY` and `COMPOSE_PROJECT_NAME` are set by arcon and can't be used.
- Values are stored as plain text in the spec file.

Variables only reach a container if `compose.yaml` passes them on, for example:

```yaml
services:
  wordpress:
    image: wordpress:${WP_VERSION:-latest}
    environment:
      WORDPRESS_DB_PASSWORD: ${WORDPRESS_DB_PASSWORD}
```

## Bundles

A bundle is a tar archive (usually `.tar.gz`) with everything an app is launched from: a compose file and
optional extra files such as configs or scripts. arcon extracts it into the app folder, so the compose file can
refer to the extra files with relative paths (`./conf/nginx.conf:/etc/nginx/nginx.conf:ro`).

```bash
cd myapp && tar -czf ../myapp.tar.gz .    # or: tar -czf myapp.tar.gz myapp
```

- The compose file must be at the root: `compose.yaml`, `compose.yml`, `docker-compose.yaml` or
  `docker-compose.yml` (first match wins). If the archive holds a single folder, that folder is the root.
- Only regular files and folders: links, absolute paths and `..` are rejected.
- `compose.override.yaml` and `compose.traefik.yaml` are rejected, since arcon generates them.
- macOS metadata (`._*`, `.DS_Store`, `__MACOSX/`) is skipped.
- Limits: 100 MB upload, 200 MB and 1000 entries extracted.

Updating an app from a bundle extracts it over the app folder:

- Files in the bundle replace the same files in the app folder; other files, like bind mount data, are kept.
  Files dropped from a new bundle version are not removed.
- The spec (volumes, networks, routing, environment) is kept. `stackfile` points to the bundle's compose file.
- Nothing is written if the bundle is invalid, or if one of its files is a folder in the app folder.
- Running containers aren't touched; run **Up** to apply the change.

## Running an app

| Action | Runs |
|---|---|
| Up | `docker compose up --detach --remove-orphans` |
| Restart | `docker compose restart` |
| Stop | `docker compose stop` |
| Down | `docker compose down`. Removes containers and the app's networks; volumes are kept |

Apps run on the local Docker host (`unix:///var/run/docker.sock`).

## CLI

The CLI is `src/cli.py` (`arcon-cli` when built with `build_bin.sh`). The examples use an alias:

```bash
alias arcon-cli="uv run python src/cli.py"   # from the repo root

arcon-cli apps list
arcon-cli apps show <id>                       # env values are hidden
arcon-cli apps create <id> -f compose.yaml     # -f - reads stdin; --title, --description
arcon-cli apps create <id> -b myapp.tar.gz     # from a bundle
arcon-cli apps update <id> -f compose.yaml     # replace the compose file
arcon-cli apps update <id> -b myapp.tar.gz     # extract a bundle over the app folder
arcon-cli apps edit <id>                       # edit the spec in $EDITOR, validated before saving
arcon-cli apps edit <id> --compose             # edit compose.yaml
arcon-cli apps compile <id>                    # regenerate the override files
arcon-cli apps config <id>                     # print the merged compose config

arcon-cli apps up <id>                         # compiles first, unless --no-compile
arcon-cli apps restart|stop|down <id>

arcon-cli apps env list <id> [--show-values]
arcon-cli apps env set <id> NAME=VALUE ...     # NAME alone prompts for a hidden value
arcon-cli apps env unset <id> NAME ...
```

`list` and `show` also take `--json`. The CLI reads `ARCON_HOME` and `ARCON_CONFIG_DIR` like the server, so
run it with the same env (inside the arcon container, or with `.env.local` in development).
