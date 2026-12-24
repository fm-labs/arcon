# Setup Guide

## Prerequisites

- Linux Host with Docker installed
- Docker Compose installed
- On every node you also need docker installed


## Quickstart

### Primary Host Setup

First, we want to setup the primary arcon host.

**If the primary host is on a remote host, SSH into it.**

```bash
# Replace <user> and <primary-arcon-host> with your username and the hostname or IP address of the primary arcon host
ssh <user>@<primary-arcon-host>
```

**If the primary host is the local machine your are on**

you can skip the SSH step.

**Install arcon container using the install script**

```bash
curl -sSL https://raw.githubusercontent.com/fm-labs/arcon/main/install.sh | bash
```

See [Installation Guide](./installation.md) for more information


### Node Setup

If you want to connect additional nodes to the primary arcon host, follow these steps:

For each node,
- SSH into the node host
- Run the install script on every node (same command as on the primary host)
- Edit `/etc/arcon/arcon.conf.json`
  - Add ARCON_API_KEY env variable (more than 8 characters)

Then, on the primary host:
- Edit `/etc/arcon/arcon.conf.json`
  - Add each node to `docker_hosts`:
    ```json
    { "docker_hosts": { "node1": { "url": "node+https://node1:3443", "api_key": "<ARCON_API_KEY of node1>" } } }
    ```
- Restart arcon

See [Container hosts](./developer/container-hosts.md) for all options.



## Setup with docker compose

Example docker compose setup for a primary host


```yaml
services:
  
  arcon:
    image: fmlabs/arcon:latest
    volumes:
      - "/var/run/docker.sock:/var/run/docker.sock:ro"
      - "arcon-data:/arcon"

volumes:
  arcon-data:
    name: arcon_data   # fixed name, so arcon finds it on the host (see ARCON_HOST_HOME)

```