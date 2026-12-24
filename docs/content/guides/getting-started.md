# Getting started

Install arcon, log in, and change the default password. Takes about five minutes.

You need a Linux server with Docker. No Docker yet? See [Docker setup](docker-setup.md).

## 1. Install

```bash
curl -fsSL https://raw.githubusercontent.com/fm-labs/arcon/refs/heads/main/install.sh | bash
```

This pulls `fmlabs/arcon:latest` and starts a container named `arcon` with your Docker socket and a `arcon-data` volume.
Running it again updates arcon to the latest image; your data stays in the volume.

## 2. Get the admin password

On the first start, arcon creates the user `operator` with a random password and writes it to the log once:

```bash
docker logs arcon 2>&1 | grep "Admin user"
```

Save it. It's not shown again.

## 3. Log in

Open `http://<your-server>:3080` (or `https://<your-server>:3443`, which uses a self-signed certificate,
so your browser will warn once). Log in as `operator`.

## 4. Change the password

1. Open **RPC** in the sidebar.
2. Pick `user.change_password`.
3. Enter `operator`, the old password, and the new one twice. Run it.

## 5. Look around

- **Containers** shows your local Docker host as `localhost`. Click **Connect** to load it.
- Next: [Connect more hosts](connect-hosts.md) or [deploy an app stack](deploy-app-stack.md).

## Custom install options

`install.sh` reads these env vars (or `/etc/arcon/install.env`, if it exists):

| Variable | Default |
|---|---|
| `ARCON_PORT` / `ARCON_PORT_SSL` | `3080` / `3443` |
| `ARCON_CONTAINER_NAME` | `arcon` |
| `ARCON_DATA_VOLUME` | `arcon-data`: volume name or absolute host path, mounted at `/arcon`. The script passes its host path as `ARCON_HOST_HOME` |
| `ARCON_IMAGE` | `fmlabs/arcon:latest` |
| `ARCON_DOCKER_EXTRA_VOLUMES` | extra `-v` options (set in `install.env`) |

Env vars for arcon itself go in `/etc/arcon/docker.env`; the script passes it with `--env-file`.
