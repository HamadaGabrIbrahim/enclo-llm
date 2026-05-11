#!/usr/bin/env bash
# Install enclo-llm + opencode on macOS or Linux.
#
# This is the GitHub copy with placeholder values. The customer-facing
# installer is served from https://enclo.ai/install.sh which substitutes
# the current upstream URL and trial API key at request time.
set -euo pipefail

UPSTREAM_URL="${ENCLO_INSTALL_UPSTREAM_URL:-PLACEHOLDER_UPSTREAM_URL}"
UPSTREAM_KEY="${ENCLO_INSTALL_UPSTREAM_KEY:-PLACEHOLDER_UPSTREAM_KEY}"

bold() { printf "\033[1m%s\033[0m\n" "$*"; }
warn() { printf "\033[33m%s\033[0m\n" "$*"; }
fail() { printf "\033[31merror:\033[0m %s\n" "$*" >&2; exit 1; }

case "$(uname -s)" in
  Darwin|Linux) ;;
  *) fail "This installer supports macOS and Linux only. Got: $(uname -s)" ;;
esac

if [[ "$UPSTREAM_URL" == "PLACEHOLDER_UPSTREAM_URL" || "$UPSTREAM_KEY" == "PLACEHOLDER_UPSTREAM_KEY" ]]; then
  warn "This is the GitHub copy of install.sh with placeholder values."
  warn "Use the trial installer URL we emailed you, or set ENCLO_INSTALL_UPSTREAM_URL"
  warn "and ENCLO_INSTALL_UPSTREAM_KEY before piping this script to bash."
fi

if ! command -v uv >/dev/null 2>&1; then
  bold "Installing uv (Python tool runner)..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

bold "Installing enclo-llm..."
uv tool install --force "git+https://github.com/enclo/enclo-llm@main"

if ! command -v opencode >/dev/null 2>&1; then
  if command -v npm >/dev/null 2>&1; then
    bold "Installing OpenCode..."
    npm install -g opencode-ai
  else
    warn "npm not found. Install Node.js 20+ from https://nodejs.org and re-run."
    warn "Skipping OpenCode install."
  fi
fi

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

OC_DIR="$HOME/.config/opencode"
mkdir -p "$OC_DIR"
cat > "$OC_DIR/opencode.json" <<'EOF'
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
        "qwen3-coder": { "name": "Qwen3-Coder Next" }
      }
    }
  },
  "model": "enclo/qwen3-coder"
}
EOF

bold "Done."
echo
echo "Next:"
echo "  1) In one terminal:    enclo start"
echo "  2) In another:         cd <your-project> && opencode"
echo
