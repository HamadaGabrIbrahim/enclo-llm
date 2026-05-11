from __future__ import annotations

import os
import tomllib
from dataclasses import dataclass
from pathlib import Path


def _config_path() -> Path:
    override = os.environ.get("ENCLO_CONFIG")
    if override:
        return Path(override).expanduser()
    return Path.home() / ".config" / "enclo" / "config.toml"


@dataclass(frozen=True)
class Config:
    upstream_url: str
    upstream_key: str
    listen_host: str
    listen_port: int


def load_config() -> Config:
    path = _config_path()
    data: dict = {}
    if path.exists():
        with open(path, "rb") as f:
            data = tomllib.load(f)

    upstream = data.get("upstream", {}) if isinstance(data, dict) else {}
    listen = data.get("listen", {}) if isinstance(data, dict) else {}

    upstream_url = os.environ.get("ENCLO_UPSTREAM_URL", upstream.get("url"))
    upstream_key = os.environ.get("ENCLO_UPSTREAM_KEY", upstream.get("key"))

    if not upstream_url or not upstream_key:
        raise SystemExit(
            f"enclo: missing upstream configuration.\n"
            f"  Expected {path} with:\n"
            f"    [upstream]\n"
            f'    url = "https://..."\n'
            f'    key = "sk-..."\n'
            f"  Or env vars ENCLO_UPSTREAM_URL and ENCLO_UPSTREAM_KEY."
        )

    return Config(
        upstream_url=upstream_url.rstrip("/"),
        upstream_key=upstream_key,
        listen_host=os.environ.get("ENCLO_HOST", listen.get("host", "127.0.0.1")),
        listen_port=int(os.environ.get("ENCLO_PORT", listen.get("port", 4000))),
    )
