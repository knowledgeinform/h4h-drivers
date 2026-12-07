#!/bin/bash
VERSION=$(head -n 1 VERSION.txt)

PROFILE=${1:-""}
if [ -z "$PROFILE" ]; then
    # no PROFILE arg, run without specification
    DOCKER_IMAGE_TAG=${VERSION} docker compose stop
else
    # run with profile
    DOCKER_IMAGE_TAG=${VERSION} docker compose --profile $PROFILE stop
fi