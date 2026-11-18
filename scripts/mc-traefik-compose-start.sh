#!/bin/bash

set -euax

MC_TEMPLATES=${MC_TEMPLATES:-/var/lib/mc/templates}

if [ ! -d "${MC_HOME}" ]; then
   echo "MC_HOME directory does not exist: ${MC_HOME}"
   exit 1
fi

mkdir -p ${MC_HOME}/apps/.mc/traefik

cp -r ${MC_TEMPLATES}/mc-traefik/* ${MC_HOME}/apps/.mc/mc-traefik/
cd ${MC_HOME}/apps/.mc/mc-traefik/

docker compose stop || true

# write env file
ENV_FILE=${MC_HOME}/apps/.mc/mc-traefik/.env

TRAEFIK_DASHBOARD_ADMIN_USER=${TRAEFIK_DASHBOARD_ADMIN_USER:-admin}
TRAEFIK_DASHBOARD_ADMIN_PASSWORD=${TRAEFIK_DASHBOARD_ADMIN_PASSWORD:-$(openssl rand -base64 12)}

echo "# Traefik configuration" > $ENV_FILE
echo "TRAEFIK_DASHBOARD_ADMIN_USER=${TRAEFIK_DASHBOARD_ADMIN_USER}" >> $ENV_FILE
echo "TRAEFIK_DASHBOARD_ADMIN_PASSWORD=${TRAEFIK_DASHBOARD_ADMIN_PASSWORD}" >> $ENV_FILE
echo "TRAEFIK_LOG_LEVEL=INFO" >> $ENV_FILE

docker network create traefik 2>/dev/null || true
docker volume create mc_traefik_letsencrypt

exec docker compose up -d