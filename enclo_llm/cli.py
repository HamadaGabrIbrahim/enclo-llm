from __future__ import annotations

import typer
import uvicorn

from . import __version__
from .config import load_config

app = typer.Typer(help="Enclo LLM local proxy", no_args_is_help=False)


def _do_start() -> None:
    cfg = load_config()
    typer.echo(f"enclo {__version__}")
    typer.echo(f"  listening on  http://{cfg.listen_host}:{cfg.listen_port}")
    typer.echo(f"  forwarding to {cfg.upstream_url}")
    typer.echo(f"  point opencode at  http://{cfg.listen_host}:{cfg.listen_port}/v1")
    typer.echo("")
    typer.echo("Ctrl-C to stop.")
    uvicorn.run(
        "enclo_llm.server:app",
        host=cfg.listen_host,
        port=cfg.listen_port,
        log_level="warning",
        access_log=False,
    )


@app.callback(invoke_without_command=True)
def _root(ctx: typer.Context) -> None:
    if ctx.invoked_subcommand is None:
        _do_start()


@app.command()
def start() -> None:
    """Start the local proxy (foreground; Ctrl-C to stop)."""
    _do_start()


@app.command()
def version() -> None:
    """Print the installed version."""
    typer.echo(__version__)


@app.command("config")
def show_config() -> None:
    """Print the resolved configuration (key is masked)."""
    cfg = load_config()
    masked = cfg.upstream_key[:6] + "…" if len(cfg.upstream_key) > 6 else "***"
    typer.echo(f"upstream_url:  {cfg.upstream_url}")
    typer.echo(f"upstream_key:  {masked}")
    typer.echo(f"listen:        {cfg.listen_host}:{cfg.listen_port}")


def main() -> None:
    app()
