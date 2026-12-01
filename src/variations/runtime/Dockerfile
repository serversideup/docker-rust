ARG BASE_IMAGE='debian:trixie-slim'

##########
# Runtime: Main Image
##########
FROM ${BASE_IMAGE}

ARG DEPENDENCY_PACKAGES_ALPINE="\
    ca-certificates \
    curl \
    shadow \
    tzdata"
ARG DEPENDENCY_PACKAGES_DEBIAN="\
    ca-certificates \
    curl \
    procps \
    tzdata"
ARG REPOSITORY_BUILD_VERSION='dev'

LABEL org.opencontainers.image.title="serversideup/rust (runtime)" \
    org.opencontainers.image.description="Production-ready containers for Laravel Rust applications. Runs your compiled application as an unprivileged user with health checks, graceful shutdowns, and automated migrations." \
    org.opencontainers.image.url="https://serversideup.net/open-source/docker-rust/" \
    org.opencontainers.image.source="https://github.com/serversideup/docker-rust" \
    org.opencontainers.image.vendor="ServerSideUp" \
    org.opencontainers.image.authors="Jay Rogers (@jaydrogers)" \
    org.opencontainers.image.version="${REPOSITORY_BUILD_VERSION}" \
    org.opencontainers.image.licenses="GPL-3.0-or-later"

ENV APP_BASE_DIR=/var/www/html \
    APP_BASE_PATH=/var/www/html \
    APP_BINARY=/usr/local/bin/app \
    AUTORUN_ENABLED=false \
    DISABLE_DEFAULT_CONFIG=false \
    HEALTHCHECK_PATH=/up \
    LOG_OUTPUT_LEVEL=warn \
    SERVER_HOST=0.0.0.0 \
    SERVER_PORT=8080 \
    SHOW_WELCOME_MESSAGE=true

COPY --chmod=755 src/common/ /

RUN docker-rust-serversideup-dep-install-alpine "${DEPENDENCY_PACKAGES_ALPINE}" && \
    docker-rust-serversideup-dep-install-debian "${DEPENDENCY_PACKAGES_DEBIAN}" && \
    \
    # Debian ships www-data (33:33). Alpine ships only the group (82), so create the user.
    if ! id www-data > /dev/null 2>&1; then \
        adduser -u 82 -D -S -H -h /var/www -s /sbin/nologin -G www-data www-data; \
    fi && \
    \
    # The application files stay owned by root, so the process can't modify them.
    # Only storage is writable by the unprivileged user.
    mkdir -p \
        "${APP_BASE_DIR}/storage/app" \
        "${APP_BASE_DIR}/storage/framework/cache" \
        "${APP_BASE_DIR}/storage/framework/sessions" \
        "${APP_BASE_DIR}/storage/logs" && \
    chmod 755 /var/www "${APP_BASE_DIR}" && \
    docker-rust-serversideup-set-file-permissions --owner www-data:www-data && \
    \
    echo "${REPOSITORY_BUILD_VERSION}" > /etc/serversideup-rust-version

WORKDIR ${APP_BASE_DIR}

USER www-data

EXPOSE 8080

STOPSIGNAL SIGTERM

HEALTHCHECK --start-period=60s --start-interval=3s --interval=10s --timeout=3s --retries=3 \
    CMD curl --fail --silent --show-error --output /dev/null "http://127.0.0.1:${SERVER_PORT}${HEALTHCHECK_PATH}" || exit 1

ENTRYPOINT ["docker-rust-serversideup-entrypoint"]

CMD ["serve"]
