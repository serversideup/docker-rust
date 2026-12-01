# serversideup/rust

Docker images for running [Laravel Rust](https://laravel.com/rust) apps on your own infrastructure. You compile your app into a single binary and copy it into the image. The image runs that binary as an unprivileged user. It adds a health check, a clean shutdown when Docker stops the container, and optional database migrations on startup.

> [!WARNING]
> **This is a sandbox experiment. Do not use it in production.** Laravel Rust is in beta (0.x), and these images are a prototype built against `laravel-rust` 0.1.2 and the official starter. Image names, tags, environment variables, and behavior can change or disappear without notice.

## Image tags

Each GitHub release publishes `serversideup/rust` to Docker Hub and GHCR for `linux/amd64` and `linux/arm64`. Prereleases publish the same tags with a `beta-` prefix.

| Tag | Base OS |
|---|---|
| `runtime-trixie`, `runtime-debian`, `runtime`, `debian`, `latest` | Debian 13 (trixie) slim |
| `runtime-alpine3.24`, `runtime-alpine`, `alpine` | Alpine 3.24 |

Every tag except `latest` also gets a copy pinned to the release, such as `runtime-debian-v0.1.0`. Images are rebuilt every week to pick up OS security updates. Until the first release is out, build the images yourself as shown below.

## Try it with the official starter

You need Docker and Git. Build the runtime image locally, then build the [official starter app](https://github.com/laravel/rust) on top of it:

```bash
scripts/dev.sh --os debian
scripts/build-starter.sh --os debian
```

The first build compiles every Rust dependency and takes a few minutes. You now have `serversideup/rust:runtime-debian` and `laravel-rust-app:debian`.

To run the starter with Postgres, a queue worker, and a scheduler, copy [examples/starter/compose.yml](examples/starter/compose.yml) into a directory and start it:

```bash
export APP_KEY="$(docker run --rm -e SHOW_WELCOME_MESSAGE=false laravel-rust-app:debian key:generate --show)"
docker compose up
```

Open `http://localhost:8080` to see the starter's welcome page.

For Alpine, pass `--os alpine` to both scripts and set `BASE_OS=alpine` before `docker compose up`. The Alpine image is about half the size, and its cold build takes about twice as long.

## Use it in your own app

Copy [examples/starter/Dockerfile](examples/starter/Dockerfile) and [examples/starter/.dockerignore](examples/starter/.dockerignore) into an app you created with `laravel new`, then build it:

```bash
docker build --build-arg BASE_OS=debian -t my-app .
```

The Dockerfile has three parts:

1. **Frontend:** Node runs `npm ci` and `npm run build`, which writes `public/build`.
2. **Rust:** [cargo-chef](https://github.com/LukeMathWalker/cargo-chef) compiles your dependencies in their own layer, then `cargo install` builds your app. After a code change, a rebuild takes seconds instead of minutes.
3. **Runtime:** it copies the binary to `/usr/local/bin/app`, plus `public/` and `resources/views`. Laravel Rust reads those from disk at runtime and compiles migrations into the binary.

A few things to know:

- Commit your `Cargo.lock`. The Dockerfile builds with `--locked`.
- Set `APP_URL` to the address people use to reach your app. In production, Laravel Rust only answers requests for that host and its subdomains.
- Don't copy `storage/` into the image. The image already creates one that the app user can write to.
- The Alpine image needs a musl binary. The Dockerfile builds one in `rust:1.99-alpine` when you pass `BASE_OS=alpine`.
- Inertia server-side rendering isn't supported yet. It needs Node in the runtime image.

## Run workers and the scheduler

Use the same image with a different command. A command that isn't a program in the image, such as `queue:work`, runs as a subcommand of your app binary.

```yaml
services:
  app:
    image: my-app
    environment:
      AUTORUN_ENABLED: "true"

  worker:
    image: my-app
    command: ["queue:work"]
    healthcheck:
      test: ["CMD", "healthcheck-queue"]

  scheduler:
    image: my-app
    command: ["schedule:work"]
    init: true
    healthcheck:
      test: ["CMD", "healthcheck-schedule"]
```

The Laravel Rust docs run the scheduler from cron and describe `schedule:work` as a local tool. In a container, `schedule:work` does what that cron entry does: it starts a fresh `schedule:run` process every minute. The scheduler sets `init: true` so Docker's init cleans up those processes after they exit.

Your app is PID 1 in the container. When Docker sends `SIGTERM`, it stops cleanly within `SERVER_SHUTDOWN_TIMEOUT` (20 seconds by default).

## Environment variables

| Variable | Default | What it does |
|---|---|---|
| `SERVER_HOST` | `0.0.0.0` | Address the app listens on. Laravel Rust defaults to `127.0.0.1`, which can't be reached from outside the container. |
| `SERVER_PORT` | `8080` | Port the app listens on. A port above 1024 lets the app run without root. |
| `APP_BASE_PATH` | `/var/www/html` | Where the app reads `public/`, `resources/`, and `storage/`. It's also the working directory, where Laravel Rust looks for a `.env` file. |
| `APP_BINARY` | `/usr/local/bin/app` | Your compiled app. |
| `HEALTHCHECK_PATH` | `/up` | Path the image's `HEALTHCHECK` requests. The starter registers `/up` in `src/app.rs`. |
| `AUTORUN_ENABLED` | `false` | Runs the automations below before `serve`. Other commands, such as `queue:work`, skip them, so workers can share the web container's environment. |
| `AUTORUN_LARAVEL_MIGRATION` | `true` | Runs `migrate --force` when automations are on. |
| `AUTORUN_LARAVEL_MIGRATION_TIMEOUT` | `30` | Seconds to keep retrying the migration while the database starts. |
| `AUTORUN_LARAVEL_MIGRATION_MODE` | `default` | `default` runs `migrate`. `fresh` runs `migrate:fresh`, which drops every table first. |
| `AUTORUN_LARAVEL_MIGRATION_SEED` | `false` | Adds `--seed`. |
| `AUTORUN_LARAVEL_MIGRATION_DATABASE` | | Comma-separated connections to migrate, such as `postgres,analytics`. Empty migrates the default connection. |
| `AUTORUN_LARAVEL_MIGRATION_FORCE` | `true` | Adds `--force`, which skips the confirmation prompt in production. |
| `LOG_OUTPUT_LEVEL` | `warn` | Set to `debug` to trace every startup script. Your app's own log level is `LOG_LEVEL`. |
| `SHOW_WELCOME_MESSAGE` | `true` | Prints the container info banner on startup. |
| `DISABLE_DEFAULT_CONFIG` | `false` | Turns off the banner and the automations. |

Everything else, such as `APP_KEY`, `APP_URL`, `DATABASE_URL`, and `QUEUE_CONNECTION`, is read by Laravel Rust itself. See its [configuration docs](https://laravel.com/rust/docs).

## Security defaults

The container runs as `www-data`: UID 33 on Debian and UID 82 on Alpine. Your binary and app files are owned by root. The running app can read them but can't change them. Only `/var/www/html/storage` is writable.

To match your host user in development, change the IDs in your own build stage:

```dockerfile
USER root
RUN docker-rust-serversideup-set-id www-data 1000:1000 && \
    docker-rust-serversideup-set-file-permissions --owner 1000:1000
USER www-data
```

The app serves plain HTTP. Put Traefik or Caddy in front of it for TLS, and add that proxy to Laravel Rust's trusted proxies.

## Add your own startup scripts

Scripts in `/etc/entrypoint.d/` run in number order before your app starts, for example `/etc/entrypoint.d/60-warm-cache.sh`. A script that exits with an error stops the container before your app starts.

## Run the tests

CI runs these on every pull request, on native amd64 and arm64 runners, and publishes nothing that fails. To run them locally:

```bash
scripts/test-image.sh serversideup/rust:runtime-debian laravel-rust-app:debian
scripts/test-image.sh serversideup/rust:runtime-alpine laravel-rust-app:alpine
```

The first argument is the runtime image. Most tests use a fake app binary and don't need a Rust build. The optional second argument is an app image built on that runtime image, such as the one `scripts/build-starter.sh` makes. The startup and shutdown tests need it and are skipped without it. Set `TEST_ONLY=lifecycle` to run one test file.

To check workflow and script changes the way CI does, run `scripts/lint.sh`. It needs Docker, `jq`, and `yq`.

## Known gaps

- No Inertia server-side rendering.
- Two web containers that start at once both run `migrate`. Laravel Rust 0.1.2 has no `--isolated` flag to stop that, so run one web container with `AUTORUN_ENABLED` or migrate as a separate deploy step.
- Reverb isn't covered. Laravel Rust documents `reverb:start` as a local development server.

## License

GPL-3.0-or-later, the same as [serversideup/php](https://github.com/serversideup/docker-php). Maintained by [Server Side Up](https://serversideup.net).
