# shellcheck shell=bash
# Defaults that keep a compromised app from taking over the container.

test_runs_as_an_unprivileged_user() {
    local uid
    uid=$(docker run --rm "$image" id -u | tail -n1)
    [ "$uid" != "0" ] || fail "Container runs as root by default"
}

# A COPY without --chmod gives existing destination directories the build context's modes.
# Sticky directories like /tmp are expected.
test_has_no_world_writable_files_or_directories() {
    local world_writable
    world_writable=$(docker run --rm --user root --entrypoint sh "$image" -c \
        'find / -xdev -perm -0002 \( -type d ! -perm -1000 -o -type f \) -print')
    [ -z "$world_writable" ] || fail "World-writable paths:"$'\n'"$world_writable"
}

# The app may write to storage, but never to its own binary or files.
test_only_storage_is_writable_by_the_app_user() {
    local result
    result=$(docker run --rm "${fake_app[@]}" "$image" sh -c '
        for path in "$APP_BASE_DIR" "$APP_BASE_DIR/storage" "$APP_BASE_DIR/storage/logs" "$APP_BASE_DIR/storage/framework/sessions" /usr/local/bin; do
            if [ -w "$path" ]; then echo "writable:$path"; else echo "readonly:$path"; fi
        done' | grep -E '^(writable|readonly):' | paste -sd ' ' -)
    expected="readonly:/var/www/html writable:/var/www/html/storage writable:/var/www/html/storage/logs writable:/var/www/html/storage/framework/sessions readonly:/usr/local/bin"
    [ "$result" = "$expected" ] || fail "Expected: $expected"$'\n'"Got:      $result"
}
