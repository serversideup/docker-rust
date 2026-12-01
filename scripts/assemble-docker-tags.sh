#!/usr/bin/env bash
set -euo pipefail

# Usage: assemble-docker-tags.sh
#
# Prints the comma-separated tags for one image, canonical tag first, and saves them
# to DOCKER_TAGS in GITHUB_ENV when run in CI. Every tag goes to every repository.
#
# Environment:
#   DOCKER_REGISTRY_REPOSITORIES  Comma-separated, such as docker.io/serversideup/rust,ghcr.io/serversideup/rust
#   VARIATION, OS, FAMILY         The image, such as runtime, trixie, debian
#   DEFAULT_VARIATION, DEFAULT_OS "true" when the image gets the shorter tags
#   DOCKER_TAG_PREFIX             Optional, such as "beta" or a pull request number
#   RELEASE_TYPE                  "latest" lets the default image take the latest tag
#   GITHUB_RELEASE_TAG            Optional, such as v1.0.0, used when GITHUB_REF_TYPE is "tag"
#   GITHUB_REF_TYPE               "tag" for release builds

: "${DOCKER_TAG_PREFIX:=}"
: "${RELEASE_TYPE:=testing}"
: "${GITHUB_RELEASE_TAG:=}"
: "${GITHUB_REF_TYPE:=}"

IFS=',' read -r -a repositories <<< "${DOCKER_REGISTRY_REPOSITORIES:?}"
tags=()

add_tag() {
    local suffix="$1" repository tag
    for repository in "${repositories[@]}"; do
        if [ -n "$DOCKER_TAG_PREFIX" ] && [ "$suffix" != "$DOCKER_TAG_PREFIX" ]; then
            tag="$repository:$DOCKER_TAG_PREFIX-$suffix"
        else
            tag="$repository:$suffix"
        fi
        tags+=("$tag")

        if [ -n "$GITHUB_RELEASE_TAG" ] && [ "$GITHUB_REF_TYPE" = "tag" ] && [ "$suffix" != "latest" ]; then
            tags+=("$repository:$suffix-$GITHUB_RELEASE_TAG")
        fi
    done
}

add_tag "${VARIATION:?}-${OS:?}"
add_tag "$VARIATION-${FAMILY:?}"

if [ "${DEFAULT_VARIATION:-false}" = "true" ]; then
    add_tag "$OS"
    add_tag "$FAMILY"
fi

if [ "${DEFAULT_OS:-false}" = "true" ]; then
    add_tag "$VARIATION"
fi

if [ "${DEFAULT_VARIATION:-false}" = "true" ] && [ "${DEFAULT_OS:-false}" = "true" ]; then
    if [ -z "$DOCKER_TAG_PREFIX" ] && [ "$RELEASE_TYPE" = "latest" ]; then
        add_tag "latest"
    elif [ -n "$DOCKER_TAG_PREFIX" ]; then
        add_tag "$DOCKER_TAG_PREFIX"
    fi
fi

DOCKER_TAGS=$(IFS=','; echo "${tags[*]}")
echo "$DOCKER_TAGS"

if [ "${CI:-}" = "true" ]; then
    echo "DOCKER_TAGS=$DOCKER_TAGS" >> "$GITHUB_ENV"
fi
