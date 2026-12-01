#!/usr/bin/env bash
set -uo pipefail

# Usage: scripts/tests/run.sh
#
# Tests the CI helper scripts. Tags are what users pull, so every case spells out the
# full list a build would publish.

cd "$(dirname "$0")/../.." || exit 1

failures=0

expect_tags() {
    local name="$1" expected="$2" actual
    shift 2
    actual=$(env -i PATH="$PATH" "$@" bash scripts/assemble-docker-tags.sh 2>&1 | tr ',' '\n')
    if [ "$actual" = "$(echo "$expected" | sed '/^$/d')" ]; then
        echo "✅ $name"
    else
        echo "❌ $name"
        diff <(echo "$expected" | sed '/^$/d') <(echo "$actual") | sed 's/^/   /'
        failures=$((failures + 1))
    fi
}

repo=DOCKER_REGISTRY_REPOSITORIES=docker.io/serversideup/rust
debian=(VARIATION=runtime OS=trixie FAMILY=debian DEFAULT_VARIATION=true DEFAULT_OS=true)
alpine=(VARIATION=runtime OS=alpine3.24 FAMILY=alpine DEFAULT_VARIATION=true DEFAULT_OS=false)

expect_tags "default image gets every alias and latest" "
docker.io/serversideup/rust:runtime-trixie
docker.io/serversideup/rust:runtime-debian
docker.io/serversideup/rust:trixie
docker.io/serversideup/rust:debian
docker.io/serversideup/rust:runtime
docker.io/serversideup/rust:latest
" "$repo" "${debian[@]}" RELEASE_TYPE=latest

expect_tags "alpine gets its own aliases but not latest" "
docker.io/serversideup/rust:runtime-alpine3.24
docker.io/serversideup/rust:runtime-alpine
docker.io/serversideup/rust:alpine3.24
docker.io/serversideup/rust:alpine
" "$repo" "${alpine[@]}" RELEASE_TYPE=latest

expect_tags "a release adds a versioned copy of every tag except latest" "
docker.io/serversideup/rust:runtime-alpine3.24
docker.io/serversideup/rust:runtime-alpine3.24-v0.1.0
docker.io/serversideup/rust:runtime-alpine
docker.io/serversideup/rust:runtime-alpine-v0.1.0
docker.io/serversideup/rust:alpine3.24
docker.io/serversideup/rust:alpine3.24-v0.1.0
docker.io/serversideup/rust:alpine
docker.io/serversideup/rust:alpine-v0.1.0
" "$repo" "${alpine[@]}" RELEASE_TYPE=latest GITHUB_RELEASE_TAG=v0.1.0 GITHUB_REF_TYPE=tag

expect_tags "a weekly rebuild from a branch adds no versioned tags" "
docker.io/serversideup/rust:runtime-alpine3.24
docker.io/serversideup/rust:runtime-alpine
docker.io/serversideup/rust:alpine3.24
docker.io/serversideup/rust:alpine
" "$repo" "${alpine[@]}" RELEASE_TYPE=latest GITHUB_RELEASE_TAG=main GITHUB_REF_TYPE=branch

expect_tags "beta prefixes every tag and replaces latest with beta" "
docker.io/serversideup/rust:beta-runtime-trixie
docker.io/serversideup/rust:beta-runtime-debian
docker.io/serversideup/rust:beta-trixie
docker.io/serversideup/rust:beta-debian
docker.io/serversideup/rust:beta-runtime
docker.io/serversideup/rust:beta
" "$repo" "${debian[@]}" DOCKER_TAG_PREFIX=beta RELEASE_TYPE=testing

expect_tags "every tag goes to every repository" "
docker.io/serversideup/rust:runtime-alpine3.24
ghcr.io/serversideup/rust:runtime-alpine3.24
docker.io/serversideup/rust:runtime-alpine
ghcr.io/serversideup/rust:runtime-alpine
docker.io/serversideup/rust:alpine3.24
ghcr.io/serversideup/rust:alpine3.24
docker.io/serversideup/rust:alpine
ghcr.io/serversideup/rust:alpine
" DOCKER_REGISTRY_REPOSITORIES=docker.io/serversideup/rust,ghcr.io/serversideup/rust "${alpine[@]}" RELEASE_TYPE=latest

matrix=$(bash scripts/generate-matrix.sh)
if [ "$(echo "$matrix" | jq -c '[.include[] | {os, default_os}]')" = '[{"os":"trixie","default_os":true},{"os":"alpine3.24","default_os":false}]' ]; then
    echo "✅ matrix has one image per OS, with Debian as the default"
else
    echo "❌ matrix has one image per OS, with Debian as the default"
    echo "$matrix" | jq . | sed 's/^/   /'
    failures=$((failures + 1))
fi

echo
if [ "$failures" -gt 0 ]; then
    echo "$failures test(s) failed"
    exit 1
fi
echo "All script tests passed"
