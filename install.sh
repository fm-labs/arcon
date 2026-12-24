#!/bin/bash
# MissionControl install script
# This script will pull the latest MissionControl image and run it as a container.
# It will also stop and remove any existing container with the same name before starting a new one.
# It is safe to run this script multiple times, as it will always pull the latest image and restart the container.
# You can customize the behavior of this script by setting the following environment variables:
# - DOCKER_HOME: The path to the Docker home directory (default: /var/lib/docker)
# - DOCKER_SOCKET: The path to the Docker socket (default: /var/run/docker.sock)
# - ARCON_IMAGE: The name of the MissionControl Docker image to use (default: fmlabs/arcon:latest)
# - ARCON_CONTAINER_NAME: The name of the MissionControl container to create (default: arcon)
# - ARCON_PORT: The port to expose for the MissionControl web interface (default: 3080)
# - ARCON_PORT_SSL: The port to expose for the MissionControl web interface with SSL (default: 3443)
# - ARCON_DATA_VOLUME: The path to the directory where MissionControl will store its data (default: arcon-data)
set -e
# local docker settings
DOCKER=$(which docker)
#DOCKER_HOME=${DOCKER_HOME:-/var/lib/docker}
DOCKER_SOCKET=${DOCKER_SOCKET:-/var/run/docker.sock}

# default config
ARCON_IMAGE=${ARCON_IMAGE:-fmlabs/arcon:latest}
ARCON_CONTAINER_NAME=${ARCON_CONTAINER_NAME:-arcon}
ARCON_PORT=${ARCON_PORT:-3080}
ARCON_PORT_SSL=${ARCON_PORT_SSL:-3443}
ARCON_DATA_VOLUME=${ARCON_DATA_VOLUME:-arcon-data}
ARCON_DOCKER_EXTRA_VOLUMES=""
ARCON_DOCKER_EXTRA_ARGS=""

# if file /etc/arcon/docker.env exists, add it to the extra args
if [ -f /etc/arcon/docker.env ]; then
  ARCON_DOCKER_EXTRA_ARGS="--env-file /etc/arcon/docker.env"
fi

ARCON_PRE_INSTALL_HOOK=""
# default pre-install-hook
# if script /etc/arcon/hooks/pre-install exists and is executable, register as pre-install-hook
if [ -x /etc/arcon/hooks/pre-install ]; then
  ARCON_PRE_INSTALL_HOOK="/etc/arcon/hooks/pre-install"
fi

# if file /etc/arcon/install.env exists, source it
# override any ARCON_ env var there
if [ -f /etc/arcon/install.env ]; then
  source /etc/arcon/install.env
fi

echo "Installing MissionControl with the following configuration:"
echo "DOCKER=${DOCKER}"
#echo "DOCKER_HOME=${DOCKER_HOME}"
echo "DOCKER_SOCKET=${DOCKER_SOCKET}"
echo "ARCON_IMAGE=${ARCON_IMAGE}"
echo "ARCON_CONTAINER_NAME=${ARCON_CONTAINER_NAME}"
echo "ARCON_PORT=${ARCON_PORT}"
echo "ARCON_PORT_SSL=${ARCON_PORT_SSL}"
echo "ARCON_DATA_VOLUME=${ARCON_DATA_VOLUME}"
echo "ARCON_DOCKER_EXTRA_VOLUMES=${ARCON_DOCKER_EXTRA_VOLUMES}"
echo "ARCON_DOCKER_EXTRA_ARGS=${ARCON_DOCKER_EXTRA_ARGS}"

# run the pre-install-hook, if any
if [ -n "${ARCON_PRE_INSTALL_HOOK}" ]; then
  echo "Running pre-install-hook as user $USER: ${ARCON_PRE_INSTALL_HOOK}"
  if ! ${ARCON_PRE_INSTALL_HOOK}; then
    echo "Pre-install-hook failed: ${ARCON_PRE_INSTALL_HOOK}"
    exit 1
  fi
fi

# where the data lives on the host (arcon needs it for bind mounts it starts, e.g. traefik)
if [[ "${ARCON_DATA_VOLUME}" == /* ]]; then
  # bind mount: the path itself
  ARCON_HOST_HOME=${ARCON_DATA_VOLUME}
else
  # named volume: ask docker for its mountpoint
  $DOCKER volume create ${ARCON_DATA_VOLUME} >/dev/null
  ARCON_HOST_HOME=$($DOCKER volume inspect -f '{{ .Mountpoint }}' ${ARCON_DATA_VOLUME})
fi
echo "ARCON_HOST_HOME=${ARCON_HOST_HOME}"

$DOCKER stop ${ARCON_CONTAINER_NAME} && $DOCKER rm ${ARCON_CONTAINER_NAME}
$DOCKER pull ${ARCON_IMAGE} && \
exec $DOCKER run -d \
  --name ${ARCON_CONTAINER_NAME} \
  --restart always \
  --group-add $(stat -c '%g' ${DOCKER_SOCKET}) \
  -p ${ARCON_PORT}:3080 \
  -p ${ARCON_PORT_SSL}:3443 \
  -v ${ARCON_DATA_VOLUME}:/arcon \
  -e ARCON_DATA_VOLUME=${ARCON_DATA_VOLUME} \
  -e ARCON_HOST_HOME=${ARCON_HOST_HOME} \
  -v ${DOCKER_SOCKET}:/var/run/docker.sock:ro \
  ${ARCON_DOCKER_EXTRA_VOLUMES} ${ARCON_DOCKER_EXTRA_ARGS} ${ARCON_IMAGE}
