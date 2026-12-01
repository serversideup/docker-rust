# shellcheck shell=bash
# Starting and stopping a real app the way orchestrators do: wait for the HEALTHCHECK,
# then docker stop.
requires healthcheck app_image

setup() {
    start_app_container
}

test_becomes_healthy() {
    local status
    status=$(docker inspect --format '{{.State.Health.Status}}' "$container")
    [ "$status" = "healthy" ] || fail "Health status is $status"
}

test_runs_the_app_as_pid_1() {
    local cmdline
    cmdline=$(docker exec "$container" cat /proc/1/cmdline | tr '\0' ' ')
    [ "$cmdline" = "/usr/local/bin/app serve " ] || fail "PID 1 is: $cmdline"
}

# docker stop sends SIGTERM and kills the container 10s later by default, cutting off
# requests in flight during a rolling deploy. Runs last because it stops the container.
test_stops_gracefully_before_docker_kills_it() {
    local started=$SECONDS elapsed exit_code
    docker stop --time 30 "$container" >/dev/null
    elapsed=$((SECONDS - started))
    exit_code=$(docker inspect --format '{{.State.ExitCode}}' "$container")
    [ "$elapsed" -lt 10 ] || fail "Container took ${elapsed}s to stop after SIGTERM"
    [ "$exit_code" = "0" ] || { dump_container_state "$container"; fail "Container exited with $exit_code instead of 0"; }
}
