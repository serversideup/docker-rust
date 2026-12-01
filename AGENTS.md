# AGENTS.md

Rules for changing this repo that aren't obvious from the code.

- Scripts in `src/` are POSIX `sh`, not bash. Alpine's `/bin/sh` runs them.
- One Dockerfile per variation. Debian and Alpine differences go in the `docker-rust-serversideup-dep-install-*` helpers, not in separate Dockerfiles.
- Every runtime setting is an environment variable. Don't template config files at startup, because the image runs unprivileged and can't write outside `storage/`.
- The app binary must stay PID 1. The entrypoint ends with `exec`, and no supervisor or init goes in the image.
- App files stay owned by root. Only `$APP_BASE_DIR/storage` is writable by `www-data`.
- Automations run only before `serve`, never before workers or the scheduler.
- Run `scripts/test-image.sh` against both OS families, and `shellcheck --severity=warning` on every script, before calling a change done.
- `scripts/conf/base-config.yml` is the only place that lists what CI builds. The first variation and OS are the defaults and get the shorter tags.
- Tags are what users pull. Any change to `scripts/assemble-docker-tags.sh` needs a case in `scripts/tests/run.sh`.
- Publishing is all or nothing: an image reaches Docker Hub or GHCR only after it passed the image tests on amd64 and arm64.
- Run `scripts/lint.sh` before calling a workflow change done. It runs the same actionlint, zizmor, shellcheck, hadolint, and script tests as CI.
