#!/bin/sh
if [ "$SHOW_WELCOME_MESSAGE" = "false" ] || [ "$DISABLE_DEFAULT_CONFIG" = "true" ]; then
    if [ "$LOG_OUTPUT_LEVEL" = "debug" ]; then
        echo "👉 $0: Container info display was skipped."
    fi
    exit 0
fi

if [ -x "$APP_BINARY" ]; then
    APP_BINARY_STATUS="✅ $APP_BINARY"
else
    APP_BINARY_STATUS="❌ Not found at $APP_BINARY"
fi

echo '
--------------------------------------------------------------------
 ____                             ____  _     _        _   _
/ ___|  ___ _ ____   _____ _ __  / ___|(_) __| | ___  | | | |_ __
\___ \ / _ \  __\ \ / / _ \  __| \___ \| |/ _` |/ _ \ | | | |  _ \
 ___) |  __/ |   \ V /  __/ |     ___) | | (_| |  __/ | |_| | |_) |
|____/ \___|_|    \_/ \___|_|    |____/|_|\__,_|\___|  \___/| .__/
                                                            |_|

Brought to you by serversideup.net
--------------------------------------------------------------------

🙌 Sponsor: https://serversideup.net/sponsor

-------------------------------------
ℹ️ Container Information
-------------------------------------
📦 Versions
• Image:         '"$(cat /etc/serversideup-rust-version)"'
• OS:            '"$(. /etc/os-release; echo "${PRETTY_NAME}")"'

👤 Container User
• User:          '"$(whoami)"'
• UID:           '"$(id -u)"'
• GID:           '"$(id -g)"'

🦀 Application
• Binary:        '"$APP_BINARY_STATUS"'
• Base Path:     '"$APP_BASE_PATH"'
• Listening On:  '"$SERVER_HOST:$SERVER_PORT"'

🔄 Runtime
• Automations:   '"$AUTORUN_ENABLED"'
• Docker CMD:    '"$DOCKER_CMD"'
'
