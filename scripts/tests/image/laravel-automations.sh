# shellcheck shell=bash
# AUTORUN_* automations (src/common/etc/entrypoint.d/50-laravel-automations.sh) against
# fixtures/app, which records each command instead of running a Laravel Rust app.

# Sets output, status, and calls (the app commands that ran, joined with ";").
run_automations() {
    local command=serve
    if [ "${1:-}" = "--command" ]; then
        command="$2"
        shift 2
    fi
    set +e
    output=$(docker run --rm "${fake_app[@]}" \
        --env AUTORUN_ENABLED=true \
        "$@" "$image" "$command" 2>&1)
    status=$?
    set -e
    calls=$(printf '%s\n' "$output" | sed -n '/^--- app calls ---$/,$p' | tail -n +2 | paste -sd ';' -)
}

expect_calls() {
    [ "$status" -eq 0 ] || fail "Container exited with status $status:"$'\n'"$output"
    [ "$calls" = "$1" ] || fail "Expected app calls: ${1:-<none>}"$'\n'"Got: ${calls:-<none>}"
}

expect_container_stopped() {
    [ "$status" -ne 0 ] || fail "Container started anyway:"$'\n'"$output"
    ! printf '%s\n' "$output" | grep -qx "fake-app: serve" || fail "The app served after the automations failed"
}

test_does_nothing_unless_autorun_is_enabled() {
    run_automations --env AUTORUN_ENABLED=false
    expect_calls "serve"
}

test_migrates_before_serving_by_default() {
    run_automations
    expect_calls "migrate --force;serve"
}

# Workers often share the web container's environment, AUTORUN_ENABLED included.
test_skips_automations_for_other_commands() {
    local log
    run_automations --command queue:work
    [ "$status" -eq 0 ] || fail "Container exited with status $status:"$'\n'"$output"
    log=$(printf '%s\n' "$output" | tail -n1)
    [ "$log" = "fake-app: queue:work" ] || fail "Expected only queue:work to run. Got:"$'\n'"$output"
    ! printf '%s\n' "$output" | grep -q "Running migrations" || fail "Migrations ran before queue:work"
}

test_migrates_each_listed_database() {
    run_automations \
        --env AUTORUN_LARAVEL_MIGRATION_DATABASE=postgres,analytics \
        --env AUTORUN_LARAVEL_MIGRATION_MODE=fresh \
        --env AUTORUN_LARAVEL_MIGRATION_SEED=true
    expect_calls "migrate:fresh --database=postgres --force --seed;migrate:fresh --database=analytics --force --seed;serve"
}

test_retries_migrations_while_the_database_starts() {
    run_automations --env FAKE_APP_FAIL_TIMES=2
    expect_calls "migrate --force;migrate --force;migrate --force;serve"
}

test_stops_the_container_when_migrations_keep_failing() {
    run_automations --env "FAKE_APP_FAILS=migrate --force" --env AUTORUN_LARAVEL_MIGRATION_TIMEOUT=2
    expect_container_stopped
}

test_stops_the_container_when_the_app_binary_is_missing() {
    run_automations --env APP_BINARY=/usr/local/bin/missing
    expect_container_stopped
}

test_rejects_an_unknown_migration_mode() {
    run_automations --env AUTORUN_LARAVEL_MIGRATION_MODE=refresh
    expect_container_stopped
}
