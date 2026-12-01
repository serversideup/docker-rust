# shellcheck shell=bash
#
# Helpers shared by every test file in this directory. scripts/test-image.sh sources
# this file and sets the image facts (has_healthcheck, app_image, fake_app, ...).
# Commands go through the image's own entrypoint so every entrypoint.d script runs.
# The entrypoint prints a welcome banner first, so a command's own output is the last line.

health_timeout_seconds=90
skip_status=200

fail() { echo "$1" >&2; exit 1; }
skip() { echo "skipped: $1"; exit "$skip_status"; }

# Skips the rest of the test file, or the rest of the test when called inside one,
# when the image lacks one of the named features.
requires() {
    local feature missing
    for feature in "$@"; do
        case "$feature" in
            healthcheck) [ -n "$has_healthcheck" ] || missing="no HEALTHCHECK" ;;
            app_image) [ -n "$app_image" ] || missing="no app image given" ;;
            *) fail "Unknown requirement: $feature" ;;
        esac
        [ -z "${missing:-}" ] || skip "$missing"
    done
}

dump_container_state() {
    echo "--- container logs ---" >&2
    docker logs "$1" >&2 2>&1 || true
    echo "--- last health check ---" >&2
    docker inspect --format '{{range .State.Health.Log}}{{.Output}}{{end}}' "$1" 2>/dev/null | tail -5 >&2 || true
}

# Starts the app image in the background and waits for its HEALTHCHECK.
# Sets container.
start_app_container() {
    local status=starting
    container=$(docker run --detach --label "$test_label" "$@" "$app_image")

    for _ in $(seq 1 "$health_timeout_seconds"); do
        status=$(docker inspect --format '{{.State.Health.Status}}' "$container" 2>/dev/null || echo "gone")
        case "$status" in
            healthy|unhealthy|gone) break ;;
        esac
        sleep 1
    done

    if [ "$status" != "healthy" ]; then
        dump_container_state "$container"
        fail "Container did not become healthy within ${health_timeout_seconds}s (status: $status)"
    fi
}

# Builds an image from the one under test with the Dockerfile instructions on stdin
# and prints its ID. It is removed when the run ends.
build_image() {
    { echo "FROM $image"; cat; } | docker build --quiet --label "$test_label" -
}
