#!/bin/sh
set -e

###################################################
# Usage: scripts/dev.sh [--os debian|alpine] [--tag TAG]
###################################################
# Builds the runtime image locally for one OS family.

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(dirname "$script_dir")"

OS="debian"
TAG=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --os)
            OS="$2"
            shift 2
            ;;
        --tag)
            TAG="$2"
            shift 2
            ;;
        *)
            echo "Usage: $0 [--os debian|alpine] [--tag TAG]"
            exit 1
            ;;
    esac
done

case "$OS" in
    debian)
        BASE_IMAGE="debian:trixie-slim"
        ;;
    alpine)
        BASE_IMAGE="alpine:3.24"
        ;;
    *)
        echo "Unsupported OS: $OS (use debian or alpine)"
        exit 1
        ;;
esac

: "${TAG:=serversideup/rust:runtime-$OS}"

docker build \
    --file "$repo_root/src/variations/runtime/Dockerfile" \
    --build-arg BASE_IMAGE="$BASE_IMAGE" \
    --tag "$TAG" \
    "$repo_root"

echo "✅ Built $TAG"
