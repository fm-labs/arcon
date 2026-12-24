# Connect more hosts

arcon can manage Docker on other servers. Hosts are listed in the `docker_hosts` section of `arcon.conf.json`.

## Edit the config

The easiest way is the **Settings** page. It's read-only until you allow edits:

```bash
echo "ARCON_API_CONF_ARCON_WRITABLE=1" | sudo tee -a /etc/arcon/docker.env
curl -fsSL https://raw.githubusercontent.com/fm-labs/arcon/refs/heads/main/install.sh | bash   # restart with the new env
```

Then open **Settings → Arcon**, edit, and save. Restart arcon after saving (`docker restart arcon`), since
the config is read at startup.

## Option A: Docker over SSH

Good for a few servers you can SSH into.

```json
{
  "docker_hosts": {
    "web1": { "url": "ssh://deploy@web1.example.com" }
  }
}
```

arcon needs an SSH key that can log in to `web1`, and the user needs access to Docker there. Keys are loaded from
`/home/arcon/.ssh` inside the container at startup, so mount a folder with your key there, e.g. in
`/etc/arcon/install.env`:

```bash
ARCON_DOCKER_EXTRA_VOLUMES="-v /etc/arcon/ssh:/home/arcon/.ssh"
```

Make the key file readable by uid 33333 (the container user), then re-run `install.sh`.

## Option B: Another arcon instance (node)

Good when the other server should run its own arcon. The primary talks to the node's API with an API key.

**On the node:**

```bash
echo "ARCON_API_KEY=$(openssl rand -hex 24)" | sudo tee -a /etc/arcon/docker.env
curl -fsSL https://raw.githubusercontent.com/fm-labs/arcon/refs/heads/main/install.sh | bash
sudo cat /etc/arcon/docker.env   # copy the key
```

**On the primary**, add the node:

```json
{
  "docker_hosts": {
    "node1": { "url": "node+https://node1.example.com:3443", "api_key": "<the key>" }
  }
}
```

## Other host types

| URL | Host |
|---|---|
| `unix:///var/run/docker.sock` | Local Docker (the default `localhost`) |
| `tcp://10.0.0.5:2375` | Docker over TCP |
| `podman+unix:///run/podman/podman.sock` | Podman |

Add `"autoconnect": true` to a host to connect it in the UI by default.

## Use it

Restart arcon, open **Containers**, and click **Connect** on the new host. If it shows **Disconnected**, check that
the host is reachable from the arcon container and the key or API key is right.
