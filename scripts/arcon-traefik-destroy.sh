#!/bin/bash

docker container stop arcon-traefik
docker container rm arcon-traefik
docker network rm traefik
exit 0
