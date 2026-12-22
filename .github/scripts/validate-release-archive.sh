#!/usr/bin/env bash
# Validates the release archives in DIST_DIR: there is one for every platform in TARGETS, each holds the third-party licenses
# and the readme images, and each is named for RELEASE_VERSION when that is set in the environment.
# WORKSPACE_FOLDER, BINARY_NAME and DIST_DIR default as set in scripts/lib/config.sh and can be set in the environment.
set -euo pipefail

# shellcheck source-path=SCRIPTDIR source=../../scripts/lib/config.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/lib/config.sh"

# Prints the path of the only archive for the given os and architecture, and fails when there is not exactly one
function archivePath() {
  local goos="$1" goarch="$2" archives

  archives=$(find "$DIST_DIR" -maxdepth 1 -name "${BINARY_NAME}_*_${goos}_${goarch}.tar.gz")
  if [[ -z "$archives" || "$archives" == *$'\n'* ]]; then
    echo "expected exactly one $goos/$goarch archive in $DIST_DIR, found: ${archives:-none}" >&2
    exit 1
  fi
  echo "$archives"
}

# Fails unless the archive is named for the release version, when there is one
function checkArchiveName() {
  local archive="$1"

  if [[ -n "${RELEASE_VERSION:-}" && "$(basename "$archive")" != "${BINARY_NAME}_${RELEASE_VERSION}_"* ]]; then
    echo "$archive is not named for version $RELEASE_VERSION"
    exit 1
  fi
}

# Fails when the archive lacks the binary, the third-party licenses or the readme images
function checkArchiveContents() {
  local archive="$1" entries

  entries=$(tar -tzf "$archive")
  if ! grep -qx "$BINARY_NAME" <<< "$entries"; then
    echo "$archive has no $BINARY_NAME"
    exit 1
  fi
  if ! grep -qx 'THIRD_PARTY_LICENSES' <<< "$entries"; then
    echo "$archive has no THIRD_PARTY_LICENSES"
    exit 1
  fi
  if ! grep -q '^docs/images/.' <<< "$entries"; then
    echo "$archive has no docs/images"
    exit 1
  fi
}

# Validates the release archive of every target in DIST_DIR
function main() {
  local target archive

  cd "$WORKSPACE_FOLDER"
  for target in "${TARGETS[@]}"; do
    archive=$(archivePath "${target%/*}" "${target#*/}")
    checkArchiveName "$archive"
    checkArchiveContents "$archive"
  done
}

main
