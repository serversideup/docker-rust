<p align="center">
	<a href="https://github.com/serversideup/docker-rust"><img src="https://raw.githubusercontent.com/serversideup/docker-rust/main/.github/img/header.png" width="1280" alt="serversideup/rust: Docker images for running Laravel Rust"></a>
</p>
<p align="center">
	<a href="https://github.com/serversideup/docker-rust/actions/workflows/action_publish-images-production.yml"><img alt="Build Status" src="https://img.shields.io/github/actions/workflow/status/serversideup/docker-rust/.github%2Fworkflows%2Faction_publish-images-production.yml"></a>
	<a href="https://github.com/serversideup/docker-rust/blob/main/LICENSE" target="_blank"><img src="https://badgen.net/github/license/serversideup/docker-rust" alt="License"></a>
	<a href="https://serversideup.net/sponsor/"><img src="https://badgen.net/badge/icon/Support%20Us?label=GitHub%20Sponsors&color=orange" alt="Support us"></a>
	<a href="https://serversideup.net/discord"><img alt="Discord" src="https://img.shields.io/discord/910287105714954251?color=blueviolet"></a>
</p>

# serversideup/rust

Docker images for running [Laravel Rust](https://laravel.com/rust) apps on any server or platform you choose. This project is a work in progress that we're building in the open.

> [!WARNING]
> **This is a sandbox experiment. Please don't run it in production yet.** Laravel Rust is still in beta (0.x), and so is this project. Image names, tags, and environment variables will probably change as we learn more.

## A single binary makes life a lot easier

Laravel Rust compiles your entire app into one binary. If you've run PHP in production, you know what a big deal that is. You don't tune PHP-FPM, maintain an NGINX config, or install extensions. It just runs. That one binary is your web server, your queue worker, and your scheduler.

## But there's still some sysadmin work to do

A binary still needs a good home. Out of the box, Laravel Rust listens on `127.0.0.1`, which you can't reach from outside a container. It needs its views and `public/` folder next to it, plus a `storage/` folder it can write to without running as root. Your migrations need to run before new code takes traffic. Your workers need health checks too.

That's the same kind of work we do in [serversideup/php](https://github.com/serversideup/docker-php), our Docker images for PHP and Laravel. This image brings it to Laravel Rust:

- Your app runs as `www-data` instead of root. The app files are owned by root, which means the app can read them but can't change them.
- It listens on `0.0.0.0:8080` out of the box.
- Your app runs as PID 1. When you run `docker stop`, it finishes the requests in progress (up to 20 seconds) before it exits.
- Set `AUTORUN_ENABLED=true` to run your migrations before the web server starts. Your queue worker and scheduler skip that step.
- One image runs your web server, `queue:work`, and `schedule:work`, with a health check for each.
- You can pick Debian or Alpine, on amd64 or arm64.

It's still early. Inertia server-side rendering and Reverb aren't covered yet. The full list is in [Known gaps](#known-gaps). If you give it a try, we'd love to hear how it goes. Jump into our [Discord](https://serversideup.net/discord) and let us know.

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

## Image tags

Each GitHub release publishes `serversideup/rust` to Docker Hub and GHCR for `linux/amd64` and `linux/arm64`. Prereleases publish the same tags with a `beta-` prefix.

| Tag | Base OS |
|---|---|
| `runtime-trixie`, `runtime-debian`, `runtime`, `debian`, `latest` | Debian 13 (trixie) slim |
| `runtime-alpine3.24`, `runtime-alpine`, `alpine` | Alpine 3.24 |

Every tag except `latest` also gets a copy pinned to the release, such as `runtime-debian-v0.1.0`. Images are rebuilt every week to pick up OS security updates. Until the first release is out, build the images yourself as shown below.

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

## Professional support
Need help running Laravel Rust in Docker?

- **[Managed Hosting](https://serversideup.net/hire-us/)** - CI/CD design, managed hosting, guaranteed uptime
- **[One-time Session](https://schedule.serversideup.net/team/serversideup/quick-chat-with-jay)** - Video + screen-sharing with core contributors
- **[Complete Development Team](https://serversideup.net/hire-us/)** - Get help from hardware to pixel and everything in between.

## Resources
- **[Laravel Rust docs](https://laravel.com/rust/docs)** for the framework itself.
- **[serversideup/php](https://github.com/serversideup/docker-php)** for our PHP and Laravel images.
- **[Discord](https://serversideup.net/discord)** for friendly support from the community and the team.
- **[GitHub](https://github.com/serversideup/docker-rust)** for source code, bug reports, and project management.

## Contributing
Bug reports and pull requests are welcome. Read [AGENTS.md](AGENTS.md) for the rules this repo follows, and run `scripts/lint.sh` before you open a pull request.

- **Bug Report**: If something breaks while you're trying these images, please [create an issue](https://github.com/serversideup/docker-rust/issues/new).
- **Community Support**: Help others on [Discord](https://serversideup.net/discord).

## License

GPL-3.0-or-later, the same as [serversideup/php](https://github.com/serversideup/docker-php).

<!-- serversideup-sponsors -->
## Our Sponsors
All of our software is free and open to the world. None of this can be brought to you without the financial backing of our sponsors.

<p align="center"><a href="https://github.com/sponsors/serversideup"><img src="https://521public.s3.amazonaws.com/serversideup/sponsors/sponsor-box.png" alt="Become a sponsor"></a></p>

### Platinum Sponsors
<a href="https://sevalla.com"><img src="https://serversideup.net/sponsors/sevalla.png" alt="Sevalla" width="500px"></a>

### Silver Sponsors
<a href="https://giga-infosystems.com"><img src="https://serversideup.net/sponsors/giga-infosystems.png" alt="GiGa infosystems" width="200px"></a>

### Bronze Sponsors
<a href="https://carepilot.com">CarePilot</a>

### Infrastructure Sponsors
These companies give us free access to the tools and infrastructure we use to build, test, and ship our open source projects. Their support helps our entire community.

<a href="https://depot.dev"><img src="https://serversideup.net/sponsors/depot.png" alt="Depot" width="250px"></a>&nbsp;&nbsp;<a href="https://hub.docker.com/u/serversideup"><img src="https://serversideup.net/sponsors/docker.png" alt="Docker" width="250px"></a>

### Individual Supporters
<a href="https://github.com/patrickkivits"><img src="https://github.com/patrickkivits.png?size=80" alt="patrickkivits" width="40px"></a>
<!-- serversideup-sponsors -->

<!-- serversideup-about -->
## About Us
We're [Dan](https://x.com/danpastori) and [Jay](https://x.com/jaydrogers) - a two-person team with a passion for open source products. We created [Server Side Up](https://serversideup.net) to help share what we learn.

<div align="center">

| <div align="center">Dan Pastori</div> | <div align="center">Jay Rogers</div> |
| --- | --- |
| <div align="center"><a href="https://x.com/danpastori"><img src="https://serversideup.net/wp-content/uploads/2023/08/dan.jpg" title="Dan Pastori" width="150px"></a><br /><a href="https://x.com/danpastori"><img src="https://serversideup.net/logos/x.svg" title="X" width="24px"></a><a href="https://github.com/danpastori"><img src="https://serversideup.net/logos/github.svg" title="GitHub" width="24px"></a></div> | <div align="center"><a href="https://x.com/jaydrogers"><img src="https://serversideup.net/wp-content/uploads/2023/08/jay.jpg" title="Jay Rogers" width="150px"></a><br /><a href="https://x.com/jaydrogers"><img src="https://serversideup.net/logos/x.svg" title="X" width="24px"></a><a href="https://github.com/jaydrogers"><img src="https://serversideup.net/logos/github.svg" title="GitHub" width="24px"></a></div> |

</div>

### Hire Us
Get two senior Laravel experts who deliver quality code with predictable monthly pricing. [Dan](https://x.com/danpastori) and [Jay](https://x.com/jaydrogers) have 30+ years of combined experience building scalable Laravel applications.

- **🎯 Complete Laravel expertise** - Full-stack development, CI/CD, database optimization, mobile apps
- **💰 Predictable pricing** - Fixed monthly subscription, no hourly billing surprises, 40%+ savings
- **⚡ Maximum productivity** - 90%+ development time, no meetings, results in days not weeks
- **🛡️ Risk-free** - 7-day money-back guarantee, cancel anytime

**[💬 Discuss Your Project →](https://serversideup.net/hire-us)**

### Find us at:

* **📖 [Blog](https://serversideup.net)** - Get the latest guides and free courses on all things web/mobile development.
* **🙋 [Community](https://community.serversideup.net)** - Get friendly help from our community members.
* **🤵‍♂️ [Get Professional Help](https://serversideup.net/professional-support)** - Get video + screen-sharing support from the core contributors.
* **💻 [GitHub](https://github.com/serversideup)** - Check out our other open source projects.
* **📫 [Newsletter](https://serversideup.net/subscribe)** - Skip the algorithms and get quality content right to your inbox.
* **🐥 [X (Twitter)](https://x.com/serversideup)** - You can also follow [Dan](https://x.com/danpastori) and [Jay](https://x.com/jaydrogers).
* **❤️ [Sponsor Us](https://github.com/sponsors/serversideup)** - Please consider sponsoring us so we can create more helpful resources.

## Our Products
If you appreciate this project, be sure to check out our other projects.

### 🛠️ Premium
- **[Self-Host Pro](https://selfhostpro.com)**: Sell self-hosted software in minutes.
- **[Spin Pro](https://getspin.pro)**: Production-ready Docker templates for shipping quickly.

### 🌍 Open Source
- **[Spin](https://serversideup.net/open-source/spin/)**: Docker Simplified. Deploy Anywhere. Zero Downtime. Any OS. <!-- repo:serversideup/spin -->
- **[Financial Freedom](https://serversideup.net/open-source/financial-freedom/)**: Open source alternative to Mint, YNAB, and more. <!-- repo:serversideup/financial-freedom -->
- **[AmplitudeJS](https://serversideup.net/open-source/amplitudejs/)**: Customize the design of any element of the HTML5 Audio Player. <!-- repo:521dimensions/amplitudejs -->
- **[webext-bridge](https://serversideup.net/open-source/webext-bridge/)**: Messaging in Web Extensions made easy. Batteries included. <!-- repo:serversideup/webext-bridge -->
- **[serversideup/ansible](https://github.com/serversideup/docker-ansible)**: Run Ansible anywhere with a lightweight and powerful Docker image. <!-- repo:serversideup/docker-ansible -->

### 📚 Books
- **[Building Browser Extensions](https://serversideup.net/products/building-multi-platform-browser-extensions/)**: Build browser extensions for Firefox, Chrome, and more.
- **[Ultimate Guide To Building APIs & SPAs](https://serversideup.net/products/ultimate-guide-to-building-apis-and-spas-with-laravel-and-nuxt3/)**: Build web and mobile apps from the same codebase.
<!-- serversideup-about -->
