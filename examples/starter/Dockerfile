# syntax=docker/dockerfile:1
ARG RUST_VERSION=1.99
ARG NODE_VERSION=24
ARG BASE_OS=debian
ARG CARGO_CHEF_VERSION=0.1.78

##########
# Frontend: Vite builds public/build
##########
FROM node:${NODE_VERSION}-slim AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

##########
# Toolchains: glibc for Debian, musl (a static binary) for Alpine
##########
FROM rust:${RUST_VERSION}-slim-trixie AS toolchain-debian

FROM rust:${RUST_VERSION}-alpine AS toolchain-alpine
RUN apk add --no-cache musl-dev

# hadolint ignore=DL3006
FROM toolchain-${BASE_OS} AS chef
ARG CARGO_CHEF_VERSION
RUN cargo install cargo-chef --locked --version "${CARGO_CHEF_VERSION}"
# The starter's .cargo/config.toml shares a build directory across projects on your machine
ENV CARGO_BUILD_BUILD_DIR=/app/target
WORKDIR /app

##########
# Dependencies: rebuilt only when Cargo.toml or Cargo.lock change
##########
FROM chef AS planner
COPY . .
RUN cargo chef prepare --recipe-path recipe.json

FROM chef AS builder
COPY --from=planner /app/recipe.json recipe.json
RUN cargo chef cook --release --locked --recipe-path recipe.json
COPY . .
# cargo install finds the binary whatever the package is named, and the image runs it as "app"
RUN cargo install --path . --locked --root /out && \
    mv /out/bin/* /out/app

##########
# Runtime
##########
FROM serversideup/rust:runtime-${BASE_OS}

COPY --from=builder /out/app /usr/local/bin/app
COPY --from=assets /app/public /var/www/html/public
COPY resources/views /var/www/html/resources/views
