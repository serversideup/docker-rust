#!/bin/sh
set -e

###################################################
# Usage: scripts/build-starter.sh [--os debian|alpine] [--ref GIT_REF]
###################################################
# Builds the official Laravel Rust starter (github.com/laravel/rust) with the
# files in examples/starter, on the local runtime image. The test suite uses the
# result as a real app. Build the runtime image first with scripts/dev.sh.

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(dirname "$script_dir")"

OS="debian"
STARTER_REF="d72b9ce"

while [ "$#" -gt 0 ]; do
    case "$1" in
        --os)
            OS="$2"
            shift 2
            ;;
        --ref)
            STARTER_REF="$2"
            shift 2
            ;;
        *)
            echo "Usage: $0 [--os debian|alpine] [--ref GIT_REF]"
            exit 1
            ;;
    esac
done

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

git clone --quiet https://github.com/laravel/rust.git "$work_dir/starter"
git -C "$work_dir/starter" checkout --quiet "$STARTER_REF"
cp "$repo_root/examples/starter/Dockerfile" "$repo_root/examples/starter/.dockerignore" "$work_dir/starter/"

# The starter doesn't commit a Cargo.lock, and the Dockerfile builds with --locked.
# A new app gets one from its first build.
if [ ! -f "$work_dir/starter/Cargo.lock" ]; then
    docker run --rm \
        --user "$(id -u):$(id -g)" \
        --env CARGO_HOME=/tmp/cargo \
        --volume "$work_dir/starter:/app" \
        --workdir /app \
        rust:1.99-slim-trixie cargo generate-lockfile --quiet
fi

docker build \
    --build-arg BASE_OS="$OS" \
    --tag "laravel-rust-app:$OS" \
    "$work_dir/starter"

echo "✅ Built laravel-rust-app:$OS from laravel/rust@$STARTER_REF"
