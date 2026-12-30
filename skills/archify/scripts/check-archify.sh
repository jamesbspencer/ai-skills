#!/usr/bin/env bash
#
# check-archify.sh - Verify Node.js >= 18 and locate an external tt-a1i/archify install
#
# Exit codes:
#   0 - Node.js >= 18 and Archify CLI found
#   1 - Node.js missing, unreadable version, or < 18
#   2 - Archify CLI not found (or invalid explicit ARCHIFY_BIN)
#   3 - Unexpected control character in detected version or path
#
# Does NOT download, install, or make any network calls.
#

set -euo pipefail

PINNED_REPO="https://github.com/tt-a1i/archify"
PINNED_VERSION="v3.5.0"
PINNED_COMMIT="e34325a"

fail_missing_node() {
  printf >&2 'Error: Node.js >= 18 is required to run Archify, but was not found or is too old.\n%s\nInstall Node.js >= 18 using your system package manager or a version manager (e.g. nvm, fnm, mise),\nthen re-run this check.\n' "${1:-}"
  exit 1
}

resolve_path() {
  local target="$1"
  if command -v realpath >/dev/null 2>&1; then
    realpath -- "$target"
    return 0
  fi
  local dir base link hops=0
  while [[ -L "$target" ]]; do
    ((++hops))
    if (( hops > 40 )); then
      echo "Error: Too many symlink levels while resolving '$target'." >&2
      exit 2
    fi
    dir="$(CDPATH="" cd -- "$(dirname -- "$target")" && pwd -P)"
    link="$(readlink -- "$target")"
    if [[ "$link" == /* ]]; then
      target="$link"
    else
      target="${dir}/${link}"
    fi
  done
  dir="$(CDPATH="" cd -- "$(dirname -- "$target")" && pwd -P)"
  base="$(basename -- "$target")"
  printf '%s/%s\n' "$dir" "$base"
}

if ! command -v node >/dev/null 2>&1; then
  fail_missing_node "Details: 'node' is not in PATH."
fi

NODE_VERSION="$(node -v 2>/dev/null || true)"
NODE_VERSION="${NODE_VERSION%$'\r'}"
_ver_no_v="${NODE_VERSION#v}"
NODE_MAJOR="${_ver_no_v%%.*}"
if [[ ! "$NODE_MAJOR" =~ ^[0-9]+$ ]] || (( 10#$NODE_MAJOR < 18 )); then
  fail_missing_node "Details: found node '${NODE_VERSION:-unknown}' (need >= 18)."
fi

ARCHIFY_BIN_FOUND=""
candidate_paths=()

if [[ -n "${ARCHIFY_BIN:-}" ]]; then
  if [[ ! -f "$ARCHIFY_BIN" || ! -r "$ARCHIFY_BIN" ]]; then
    echo "Error: ARCHIFY_BIN is set to '${ARCHIFY_BIN}', but it is not a readable file." >&2
    exit 2
  fi
  ARCHIFY_BIN_FOUND="$ARCHIFY_BIN"
fi

if [[ -z "$ARCHIFY_BIN_FOUND" && -n "${ARCHIFY_HOME:-}" ]]; then
  if [[ -f "${ARCHIFY_HOME}/bin/archify.mjs" && -r "${ARCHIFY_HOME}/bin/archify.mjs" ]]; then
    ARCHIFY_BIN_FOUND="${ARCHIFY_HOME}/bin/archify.mjs"
  elif [[ -f "${ARCHIFY_HOME}/archify/bin/archify.mjs" && -r "${ARCHIFY_HOME}/archify/bin/archify.mjs" ]]; then
    ARCHIFY_BIN_FOUND="${ARCHIFY_HOME}/archify/bin/archify.mjs"
  else
    echo "Warning: ARCHIFY_HOME='${ARCHIFY_HOME}' does not contain a readable bin/archify.mjs; continuing search." >&2
  fi
fi

if [[ -z "$ARCHIFY_BIN_FOUND" && -n "${HOME:-}" ]]; then
  candidate_paths+=(
    "${HOME}/.local/share/archify/archify/bin/archify.mjs"
    "${HOME}/.agents/skills/archify/bin/archify.mjs"
    "${HOME}/.claude/skills/archify/bin/archify.mjs"
    "${HOME}/.codex/skills/archify/bin/archify.mjs"
  )
  for p in "${candidate_paths[@]}"; do
    if [[ -f "$p" && -r "$p" ]]; then
      ARCHIFY_BIN_FOUND="$p"
      break
    fi
  done
fi

if [[ -z "$ARCHIFY_BIN_FOUND" ]] && command -v archify >/dev/null 2>&1; then
  ARCHIFY_BIN_FOUND="$(command -v archify)"
fi

if [[ -z "$ARCHIFY_BIN_FOUND" ]]; then
  printf >&2 'Error: External Archify CLI (archify/bin/archify.mjs) was not found.

Checked:
  - $ARCHIFY_BIN (if set)
  - $ARCHIFY_HOME/bin/archify.mjs and $ARCHIFY_HOME/archify/bin/archify.mjs (if set)
  - $HOME/.local/share/archify/archify/bin/archify.mjs (if HOME is set)
  - $HOME/.agents/skills/archify/bin/archify.mjs
  - $HOME/.claude/skills/archify/bin/archify.mjs
  - $HOME/.codex/skills/archify/bin/archify.mjs
  - '\''archify'\'' on PATH

To install the pinned reference (%s / %s) locally:
  git clone --depth 1 --branch %s %s "${HOME}/.local/share/archify"

Or point to an existing checkout:
  export ARCHIFY_HOME=/path/to/archify
  # or
  export ARCHIFY_BIN=/path/to/archify/bin/archify.mjs
' "$PINNED_VERSION" "$PINNED_COMMIT" "$PINNED_VERSION" "$PINNED_REPO"
  exit 2
fi

ARCHIFY_BIN_FOUND="$(resolve_path "$ARCHIFY_BIN_FOUND")"

ARCHIFY_ROOT=""
if [[ "$(basename -- "$ARCHIFY_BIN_FOUND")" == "archify.mjs" ]]; then
  _candidate_root="$(CDPATH="" cd -- "$(dirname -- "$ARCHIFY_BIN_FOUND")/.." && pwd -P)"
  if [[ -f "${_candidate_root}/SKILL.md" ]]; then
    ARCHIFY_ROOT="$_candidate_root"
  fi
fi

for val in "$NODE_VERSION" "$ARCHIFY_BIN_FOUND" "$ARCHIFY_ROOT"; do
  if [[ "$val" == *$'\n'* || "$val" == *$'\r'* ]]; then
    echo "Error: Unexpected control character in detected version or path." >&2
    exit 3
  fi
done

CHROMIUM_AVAILABLE="no"
for bin in google-chrome chromium chromium-browser; do
  if command -v "$bin" >/dev/null 2>&1; then
    CHROMIUM_AVAILABLE="yes"
    break
  fi
done

printf 'NODE_VERSION=%q\n' "$NODE_VERSION"
printf 'ARCHIFY_BIN=%q\n' "$ARCHIFY_BIN_FOUND"
if [[ -n "$ARCHIFY_ROOT" ]]; then
  printf 'ARCHIFY_ROOT=%q\n' "$ARCHIFY_ROOT"
fi
printf 'CHROMIUM_AVAILABLE=%q\n' "$CHROMIUM_AVAILABLE"
# Reminder flags: callers must pass these when invoking Archify
printf 'ARCHIFY_UPDATE_CHECK_DISABLED=1\n'
printf 'ARCHIFY_UPDATE_NOTICE_DISABLED=1\n'
