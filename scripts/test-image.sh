#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154 # variables are shared with scripts/tests/image/lib.sh and the test files
set -euo pipefail

# Usage: test-image.sh <runtime-image> [app-image]
#
# Runs a runtime image through the tests in scripts/tests/image/, one file per feature
# area. Most tests mount a fake application binary, so they need no compiled app.
# Tests that need a real server, such as the health check and graceful shutdown, use
# the app image: one built FROM the runtime image, such as examples/hello. Without it,
# those tests are skipped. Every test runs even after one fails, and the script exits
# non-zero if any did.
#
# Set TEST_ONLY to a file name without .sh (for example lifecycle) to run one area.

image="${1:?Usage: test-image.sh <runtime-image> [app-image]}"
app_image="${2:-}"
tests_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/tests/image" && pwd)"

# shellcheck source=tests/image/lib.sh
source "$tests_dir/lib.sh"

test_label="serversideup-rust-test=$$"
work_dir=$(mktemp -d)
cleanup() {
    local containers images
    containers=$(docker ps --all --quiet --filter "label=$test_label")
    images=$(docker images --quiet --filter "label=$test_label" | sort -u)
    # shellcheck disable=SC2086 # one ID per word
    [ -z "$containers" ] || docker rm --force $containers >/dev/null 2>&1 || true
    # shellcheck disable=SC2086
    [ -z "$images" ] || docker rmi --force $images >/dev/null 2>&1 || true
    rm -rf "$work_dir"
}
trap cleanup EXIT

# The container runs unprivileged, so mounted fixtures must be world readable.
fixtures_dir="$work_dir/fixtures"
cp -R "$tests_dir/fixtures" "$fixtures_dir"
chmod -R u=rwX,go=rX "$fixtures_dir"
chmod 755 "$fixtures_dir/app"
fake_app=(--volume "$fixtures_dir/app:/usr/local/bin/app:ro")

has_healthcheck=$(docker image inspect --format '{{if .Config.Healthcheck}}yes{{end}}' "$image")
os_name=$(docker run --rm --entrypoint sh "$image" -c '. /etc/os-release; echo "$PRETTY_NAME"')

failures_file="$work_dir/failures"
touch "$failures_file"

output="$work_dir/output"

report() {
    local name="$1" status="$2"
    case "$status" in
        0) echo "✅ $name" ;;
        "$skip_status") echo "⏭️  $name, $(tail -n1 "$output")" ;;
        *)
            echo "❌ $name"
            sed 's/^/   /' "$output"
            echo "$area: $name" >> "$failures_file"
            ;;
    esac
}

# A file stops early when requires skips it or setup fails.
report_file_stopped() {
    if [ "$1" -eq "$skip_status" ]; then
        echo "⏭️  $(tail -n1 "$output")"
    else
        report setup "$1"
    fi
}

# Runs in its own subshell so one file's containers and variables never reach the next.
# The file and its setup() run in that shell so the tests can use the container setup
# starts; an EXIT trap reports them when they stop it. Each test runs in a subshell with
# errexit on, so a failed command ends that test only.
run_test_file() {
    local file="$1" test_function status
    exec 3>&1
    trap 'report_file_stopped $? >&3' EXIT
    # shellcheck source=/dev/null
    source "$file" >"$output" 2>&1
    if declare -F setup >/dev/null; then
        setup >"$output" 2>&1
    fi
    trap - EXIT
    for test_function in $(grep -o '^test_[a-z0-9_]*' "$file"); do
        set +e
        ( set -e; "$test_function" ) >"$output" 2>&1
        status=$?
        set -e
        report "$(echo "${test_function#test_}" | tr _ ' ')" "$status"
    done
}

echo "🔎 Testing $image ($os_name)${app_image:+ with $app_image}"
for file in "$tests_dir"/*.sh; do
    area=$(basename "$file" .sh)
    [ "$area" != lib ] || continue
    [ -z "${TEST_ONLY:-}" ] || [ "$area" = "$TEST_ONLY" ] || continue
    echo
    echo "$area"
    set +e
    ( set -e; run_test_file "$file" )
    set -e
done

echo
if [ -s "$failures_file" ]; then
    echo "$(wc -l < "$failures_file" | tr -d ' ') test(s) failed:" >&2
    sed 's/^/  /' "$failures_file" >&2
    exit 1
fi
echo "All tests passed"
