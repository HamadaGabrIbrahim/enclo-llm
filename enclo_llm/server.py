from __future__ import annotations

from fastapi import FastAPI, Request

from . import upstream
from .config import load_config

app = FastAPI(title="Enclo LLM Proxy", version="0.1.0", docs_url=None, redoc_url=None)
_cfg = load_config()


@app.get("/healthz")
async def healthz():
    return {"ok": True, "upstream": _cfg.upstream_url}


@app.get("/v1/models")
async def models():
    return await upstream.proxy_models(_cfg)


@app.post("/v1/chat/completions")
async def chat_completions(request: Request):
    return await upstream.proxy_chat_completions(request, _cfg)


@app.post("/v1/completions")
async def completions(request: Request):
    return await upstream.proxy_chat_completions(request, _cfg)
