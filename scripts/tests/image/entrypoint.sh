# shellcheck shell=bash
# docker-rust-serversideup-entrypoint: the scripts in /etc/entrypoint.d, then the command.

# Usage: run_entrypoint <script in fixtures/entrypoint.d>... -- <command>...
# Sets output and status.
run_entrypoint() {
    local volumes=()
    while [ "$1" != "--" ]; do
        volumes+=(--volume "$fixtures_dir/entrypoint.d/$1:/etc/entrypoint.d/$1:ro")
        shift
    done
    shift
    set +e
    output=$(docker run --rm "${fake_app[@]}" "${volumes[@]}" "$image" "$@" 2>&1)
    status=$?
    set -e
}

last_line() { printf '%s\n' "$output" | tail -n1; }

# 10-second.sh exits early, which must not stop 100-third.sh.
test_runs_custom_scripts_in_numeric_order() {
    local order
    run_entrypoint 2-first.sh 10-second.sh 100-third.sh -- true
    [ "$status" -eq 0 ] || fail "Container exited with status $status:"$'\n'"$output"
    order=$(printf '%s\n' "$output" | sed -n 's/^custom-script: //p' | paste -sd ' ' -)
    [ "$order" = "2-first 10-second 100-third" ] || fail "Scripts ran in this order: ${order:-<none>}"
}

test_stops_before_the_command_when_a_script_fails() {
    run_entrypoint 20-fails.sh -- echo command-ran
    [ "$status" -eq 3 ] || fail "Expected the script's exit status 3, got $status:"$'\n'"$output"
    # The banner prints the command, so only a line of its own means it ran.
    ! printf '%s\n' "$output" | grep -qx command-ran || fail "The command ran after a script failed"
}

test_passes_a_subcommand_to_the_app_binary() {
    run_entrypoint -- route:list --json
    [ "$(last_line)" = "fake-app: route:list --json" ] || fail "Expected the app binary to run the subcommand. Got:"$'\n'"$output"
}

test_runs_an_executable_command_as_given() {
    run_entrypoint -- echo executable-ok
    [ "$(last_line)" = "executable-ok" ] || fail "Expected echo to run directly. Got:"$'\n'"$output"
}

test_runs_serve_by_default() {
    run_entrypoint --
    printf '%s\n' "$output" | grep -qx "fake-app: serve" || fail "Expected the default command to be serve. Got:"$'\n'"$output"
}

# Signals from docker stop go to PID 1, so the app must replace the entrypoint shell.
test_replaces_itself_with_the_app_as_pid_1() {
    run_entrypoint -- pid
    [ "$(last_line)" = "fake-app-pid: 1" ] || fail "Expected the app to run as PID 1. Got:"$'\n'"$output"
}
