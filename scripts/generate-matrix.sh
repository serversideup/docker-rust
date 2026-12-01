#!/usr/bin/env bash
set -euo pipefail

# Usage: generate-matrix.sh [config-file]
#
# Prints the GitHub Actions build matrix for scripts/conf/base-config.yml: one entry
# per variation and operating system, with the flags scripts/assemble-docker-tags.sh
# needs to give the defaults their shorter tags.

config_file="${1:-scripts/conf/base-config.yml}"

yq -o=json "$config_file" | jq -c '
  .variations[0] as $default_variation
  | .operating_systems[0].name as $default_os
  | { include: [
      .variations[] as $variation
      | .operating_systems[]
      | {
          variation: $variation,
          os: .name,
          family: .family,
          base_image: .base_image,
          default_variation: ($variation == $default_variation),
          default_os: (.name == $default_os)
        }
    ] }'
