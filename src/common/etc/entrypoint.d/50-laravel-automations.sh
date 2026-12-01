#!/bin/sh
script_name="laravel-automations"

: "${DISABLE_DEFAULT_CONFIG:=false}"

: "${AUTORUN_ENABLED:=false}"
: "${AUTORUN_DEBUG:=false}"

: "${AUTORUN_LARAVEL_MIGRATION:=true}"
: "${AUTORUN_LARAVEL_MIGRATION_DATABASE:=}"
: "${AUTORUN_LARAVEL_MIGRATION_FORCE:=true}"
: "${AUTORUN_LARAVEL_MIGRATION_MODE:=default}"
: "${AUTORUN_LARAVEL_MIGRATION_SEED:=false}"
: "${AUTORUN_LARAVEL_MIGRATION_TIMEOUT:=30}"

debug_log() {
    if [ "$LOG_OUTPUT_LEVEL" = "debug" ] || [ "$AUTORUN_DEBUG" = "true" ]; then
        echo "👉 DEBUG ($script_name): $1" >&2
    fi
}

if [ "$DISABLE_DEFAULT_CONFIG" = "true" ] || [ "$AUTORUN_ENABLED" = "false" ]; then
    debug_log "Skipping Laravel automations because DISABLE_DEFAULT_CONFIG is true or AUTORUN_ENABLED is false."
    exit 0
fi

# Workers and schedulers often share the web container's environment. Running
# automations only before "serve" keeps them from racing to migrate.
if [ "$APP_COMMAND" != "serve" ]; then
    debug_log "Skipping Laravel automations because the command is \"$APP_COMMAND\", not \"serve\"."
    exit 0
fi

if [ ! -x "$APP_BINARY" ]; then
    echo "❌ $script_name: AUTORUN_ENABLED is true, but the application binary was not found at $APP_BINARY."
    exit 1
fi

############################################################################
# Functions
############################################################################

convert_comma_delimited_to_space_separated() {
    echo "$1" | tr ',' ' '
}

# The binary exits with an error until the database accepts connections, so
# retrying the migration doubles as waiting for the database.
migrate_with_retries() {
    db_display_name="$1"
    shift
    output_file="$(mktemp)"
    start_time=$(date +%s)

    echo "🚀 Running migrations for $db_display_name: \"$*\""
    while true; do
        if "$@" > "$output_file" 2>&1; then
            cat "$output_file"
            rm -f "$output_file"
            return 0
        fi

        elapsed_time=$(( $(date +%s) - start_time ))
        if [ "$elapsed_time" -ge "$AUTORUN_LARAVEL_MIGRATION_TIMEOUT" ]; then
            cat "$output_file" >&2
            rm -f "$output_file"
            echo "❌ $script_name: Migrations for $db_display_name failed after ${AUTORUN_LARAVEL_MIGRATION_TIMEOUT} seconds."
            return 1
        fi

        echo "⏳ Waiting on $db_display_name... (${elapsed_time}s of ${AUTORUN_LARAVEL_MIGRATION_TIMEOUT}s)"
        debug_log "$(tail -n 1 "$output_file")"
        sleep 1
    done
}

migrate() {
    case "$AUTORUN_LARAVEL_MIGRATION_MODE" in
        default)
            migration_command="migrate"
            ;;
        fresh)
            migration_command="migrate:fresh"
            ;;
        *)
            echo "❌ $script_name: AUTORUN_LARAVEL_MIGRATION_MODE must be \"default\" or \"fresh\"."
            return 1
            ;;
    esac

    migrate_flags=""
    if [ "$AUTORUN_LARAVEL_MIGRATION_FORCE" = "true" ]; then
        migrate_flags="$migrate_flags --force"
    fi
    if [ "$AUTORUN_LARAVEL_MIGRATION_SEED" = "true" ]; then
        migrate_flags="$migrate_flags --seed"
    fi

    if [ -z "$AUTORUN_LARAVEL_MIGRATION_DATABASE" ]; then
        # shellcheck disable=SC2086
        migrate_with_retries "the default database" "$APP_BINARY" "$migration_command" $migrate_flags
        return
    fi

    for db in $(convert_comma_delimited_to_space_separated "$AUTORUN_LARAVEL_MIGRATION_DATABASE"); do
        # shellcheck disable=SC2086
        if ! migrate_with_retries "'$db'" "$APP_BINARY" "$migration_command" "--database=$db" $migrate_flags; then
            return 1
        fi
    done
}

############################################################################
# Main
############################################################################

if [ "$AUTORUN_LARAVEL_MIGRATION" = "true" ]; then
    if ! migrate; then
        exit 1
    fi
fi
