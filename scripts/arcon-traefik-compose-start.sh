#!/bin/bash

set -euax

ARCON_TEMPLATES=${ARCON_TEMPLATES:-/var/lib/arcon/templates}

if [ ! -d "${ARCON_HOME}" ]; then
   echo "ARCON_HOME directory does not exist: ${ARCON_HOME}"
   exit 1
fi

mkdir -p ${ARCON_HOME}/apps/.arcon/traefik

cp -r ${ARCON_TEMPLATES}/arcon-traefik/* ${ARCON_HOME}/apps/.arcon/arcon-traefik/
cd ${ARCON_HOME}/apps/.arcon/arcon-traefik/

docker compose stop || true

# write env file
ENV_FILE=${ARCON_HOME}/apps/.arcon/arcon-traefik/.env

TRAEFIK_DASHBOARD_ADMIN_USER=${TRAEFIK_DASHBOARD_ADMIN_USER:-admin}
TRAEFIK_DASHBOARD_ADMIN_PASSWORD=${TRAEFIK_DASHBOARD_ADMIN_PASSWORD:-$(openssl rand -base64 12)}

echo "# Traefik configuration" > $ENV_FILE
echo "TRAEFIK_DASHBOARD_ADMIN_USER=${TRAEFIK_DASHBOARD_ADMIN_USER}" >> $ENV_FILE
echo "TRAEFIK_DASHBOARD_ADMIN_PASSWORD=${TRAEFIK_DASHBOARD_ADMIN_PASSWORD}" >> $ENV_FILE
echo "TRAEFIK_LOG_LEVEL=INFO" >> $ENV_FILE

docker network create traefik 2>/dev/null || true
docker volume create arcon_traefik_letsencrypt

exec docker compose up -d