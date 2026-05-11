#!/usr/bin/env bash
# Enclo trial setup — clone this repo, then run ./setup.sh.
#
# Sets up:
#   * uv (Python tool runner) if not present
#   * the `enclo` CLI (this package)
#   * OpenCode (the TUI client)
#   * ~/.config/enclo/config.toml      pointing at the trial inference endpoint
#   * ~/.config/opencode/opencode.json wired to talk to the local enclo proxy
#
# Provide the upstream URL + API key via env vars, OR you'll be prompted:
#   ENCLO_UPSTREAM_URL="https://...proxy.runpod.net" \
#   ENCLO_UPSTREAM_KEY="sk-enclo-..." \
#   ./setup.sh

set -euo pipefail

bold() { printf "\033[1m%s\033[0m\n" "$*"; }
warn() { printf "\033[33m%s\033[0m\n" "$*"; }
fail() { printf "\033[31merror:\033[0m %s\n" "$*" >&2; exit 1; }

# --- 0. Platform check ---
case "$(uname -s)" in
  Darwin|Linux) ;;
  *) fail "This installer supports macOS and Linux only. Got: $(uname -s)" ;;
esac

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
if [ ! -f "$SCRIPT_DIR/pyproject.toml" ]; then
  fail "Run this from inside the cloned enclo-llm directory."
fi

# --- 1. Collect upstream creds ---
UPSTREAM_URL="${ENCLO_UPSTREAM_URL:-}"
UPSTREAM_KEY="${ENCLO_UPSTREAM_KEY:-}"

if [ -z "$UPSTREAM_URL" ]; then
  echo
  bold "Enter the Enclo upstream URL (provided to you separately):"
  read -r UPSTREAM_URL
fi
if [ -z "$UPSTREAM_KEY" ]; then
  echo
  bold "Enter the Enclo API key (provided to you separately):"
  read -r UPSTREAM_KEY
fi

[ -n "$UPSTREAM_URL" ] || fail "Upstream URL is required."
[ -n "$UPSTREAM_KEY" ] || fail "Upstream API key is required."

# --- 2. uv ---
if ! command -v uv >/dev/null 2>&1; then
  bold "Installing uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

# --- 3. enclo-llm (from this clone) ---
bold "Installing enclo-llm (from $SCRIPT_DIR)..."
uv tool install --force --reinstall "$SCRIPT_DIR"

# --- 4. OpenCode ---
if ! command -v opencode >/dev/null 2>&1; then
  if command -v npm >/dev/null 2>&1; then
    bold "Installing OpenCode..."
    npm install -g opencode-ai
  else
    warn "npm not found. Install Node.js 20+ from https://nodejs.org and re-run if you want OpenCode."
    warn "Skipping OpenCode install for now."
  fi
fi

# --- 5. enclo config ---
ENCLO_DIR="$HOME/.config/enclo"
mkdir -p "$ENCLO_DIR"
cat > "$ENCLO_DIR/config.toml" <<EOF
[upstream]
url = "$UPSTREAM_URL"
key = "$UPSTREAM_KEY"

[listen]
host = "127.0.0.1"
port = 4000
EOF
chmod 600 "$ENCLO_DIR/config.toml"

# --- 6. opencode config ---
OC_DIR="$HOME/.config/opencode"
mkdir -p "$OC_DIR"
cat > "$OC_DIR/opencode.json" <<'JSON'
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "enclo": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Enclo",
      "options": {
        "baseURL": "http://127.0.0.1:4000/v1",
        "apiKey": "not-used"
      },
      "models": {
        "qwen3-coder": { "name": "Qwen3-Coder Next 80B" }
      }
    }
  },
  "model": "enclo/qwen3-coder"
}
JSON

# --- 7. Done ---
echo
bold "Done."
echo
echo "Next steps:"
echo "  1. In one terminal, start the local proxy:"
echo "       enclo start"
echo
echo "  2. In another terminal, in any project directory:"
echo "       opencode"
echo
echo "Config files written:"
echo "  $ENCLO_DIR/config.toml      (upstream URL + key)"
echo "  $OC_DIR/opencode.json        (OpenCode → localhost:4000)"
