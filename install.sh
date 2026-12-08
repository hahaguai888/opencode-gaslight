#!/usr/bin/env bash
# opencode-gaslight installer for OpenCode 2 (Linux / macOS).
# Clones the plugin and registers it in ~/.config/opencode/cli.json.
#
#   curl -fsSL https://raw.githubusercontent.com/hahaguai888/opencode-gaslight/main/install.sh | bash
#
# Overrides: OPENCODE_GASLIGHT_DIR, OPENCODE_CONFIG_DIR
set -euo pipefail

REPO_URL="https://github.com/hahaguai888/opencode-gaslight.git"
INSTALL_DIR="${OPENCODE_GASLIGHT_DIR:-$HOME/.local/share/opencode-gaslight}"
CLI_JSON="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}/cli.json"

say() { printf '\033[1;36m[gaslight]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[gaslight] ERROR:\033[0m %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null 2>&1 || die "git is required (apt install git / xcode-select --install)"

# 1. Clone / update
if [ -d "$INSTALL_DIR/.git" ]; then
  say "Updating existing clone at $INSTALL_DIR"
  git -C "$INSTALL_DIR" pull --ff-only
elif [ -d "$INSTALL_DIR" ]; then
  BACKUP="$INSTALL_DIR.bak.$(date +%s)"
  say "Existing non-git directory found; moving it to $BACKUP"
  mv "$INSTALL_DIR" "$BACKUP"
  say "Cloning to $INSTALL_DIR"
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
else
  say "Cloning to $INSTALL_DIR"
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
fi

# 2. Register the plugin in cli.json. No bun install: the runtime has no
# package dependencies and OpenCode resolves @opencode/plugin/tui itself.
RUNNER=""
if command -v node >/dev/null 2>&1; then
  RUNNER="node"
elif command -v bun >/dev/null 2>&1; then
  RUNNER="bun"
else
  die "node or bun is required to edit $CLI_JSON. Add the plugin path manually:
  {
    \"plugins\": [\"$INSTALL_DIR\"]
  }"
fi

say "Registering plugin in $CLI_JSON"
"$RUNNER" "$INSTALL_DIR/scripts/cli-json.mjs" add "$CLI_JSON" "$INSTALL_DIR" >/dev/null

say "Done. Restart the TUI (or run /reload), then open a session."
say "Commands: /gaslight, /gasdel, /aiedit · config: Ctrl+P → AI Edit Config"
