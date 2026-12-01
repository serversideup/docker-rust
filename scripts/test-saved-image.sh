#!/usr/bin/env bash
set -euo pipefail

# Usage: test-saved-image.sh <runtime-image> <os-family>
#
# What CI runs for every runtime image it builds: builds the official Laravel Rust
# starter on that exact image, then runs the full test suite against both. The
# runtime image must already be pulled or loaded, on the runner's own architecture.

image="${1:?Usage: test-saved-image.sh <runtime-image> <debian|alpine>}"
family="${2:?Usage: test-saved-image.sh <runtime-image> <debian|alpine>}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# The starter's Dockerfile builds FROM serversideup/rust:runtime-<family>, so the
# image under test takes that name on this runner only.
docker tag "$image" "serversideup/rust:runtime-$family"

echo "::group::Build the Laravel Rust starter on $image"
bash "$script_dir/build-starter.sh" --os "$family"
echo "::endgroup::"

bash "$script_dir/test-image.sh" "$image" "laravel-rust-app:$family"
