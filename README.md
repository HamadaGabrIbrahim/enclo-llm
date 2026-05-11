# enclo-llm

Local proxy that forwards OpenAI-compatible API calls (from OpenCode, Aider,
Cline, etc.) to private Enclo GPU inference. Runs on your laptop. Open source
so you can read every line of what gets sent.

## Trial setup (macOS / Linux)

```sh
git clone https://github.com/HamadaGabrIbrahim/enclo-llm.git
cd enclo-llm
./setup.sh
```

The script will:
- Install `uv` (Python tool runner) if missing
- Install the `enclo` CLI from this clone
- Install OpenCode (the TUI client) via npm
- Write a config at `~/.config/enclo/config.toml` pointing at the trial endpoint
- Write `~/.config/opencode/opencode.json` so OpenCode talks to the local proxy

It will prompt for the upstream URL and API key (you'll receive these
separately). To skip the prompt:

```sh
ENCLO_UPSTREAM_URL="https://...proxy.runpod.net" \
ENCLO_UPSTREAM_KEY="sk-enclo-..." \
./setup.sh
```

## Use

Two terminals:

```sh
# Terminal 1 — leave running
enclo start
```

```sh
# Terminal 2 — in any project directory
opencode
```

OpenCode talks to `http://127.0.0.1:4000/v1`. The local proxy forwards each
request to the dedicated GPU running Qwen3-Coder-Next 80B.

## What it does (and doesn't)

- Forwards `POST /v1/chat/completions`, `POST /v1/completions`, `GET /v1/models`
- Streams Server-Sent Events without buffering
- Holds the upstream API key in `~/.config/enclo/config.toml` — never sent to your AI client
- Does not log prompt or response bodies anywhere

## CLI commands

```sh
enclo                  # alias for `enclo start`
enclo start            # run the proxy (foreground; Ctrl-C to stop)
enclo config           # show resolved config (key masked)
enclo version
```

## Configuration

`~/.config/enclo/config.toml`:

```toml
[upstream]
url = "https://your-pod.proxy.runpod.net"
key = "sk-..."

[listen]
host = "127.0.0.1"
port = 4000
```

Env-var overrides: `ENCLO_UPSTREAM_URL`, `ENCLO_UPSTREAM_KEY`, `ENCLO_HOST`,
`ENCLO_PORT`, `ENCLO_CONFIG`.

## License

Apache-2.0
