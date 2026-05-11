from __future__ import annotations

import httpx
from fastapi import HTTPException, Request
from fastapi.responses import JSONResponse, StreamingResponse

from .config import Config

_client: httpx.AsyncClient | None = None


def _get_client(cfg: Config) -> httpx.AsyncClient:
    global _client
    if _client is None:
        _client = httpx.AsyncClient(
            base_url=cfg.upstream_url,
            timeout=httpx.Timeout(connect=10.0, read=None, write=30.0, pool=10.0),
            headers={"Authorization": f"Bearer {cfg.upstream_key}"},
        )
    return _client


async def proxy_chat_completions(request: Request, cfg: Config):
    try:
        body = await request.json()
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Invalid JSON: {exc}") from exc

    streaming = bool(body.get("stream", False))
    client = _get_client(cfg)

    if streaming:
        async def gen():
            try:
                async with client.stream("POST", "/v1/chat/completions", json=body) as resp:
                    if resp.status_code >= 400:
                        err = await resp.aread()
                        yield err
                        return
                    async for chunk in resp.aiter_raw():
                        yield chunk
            except httpx.HTTPError as exc:
                yield f"data: {{\"error\": \"{type(exc).__name__}: {exc}\"}}\n\n".encode()

        return StreamingResponse(
            gen(),
            media_type="text/event-stream",
            headers={
                "Cache-Control": "no-cache",
                "Connection": "keep-alive",
                "X-Accel-Buffering": "no",
            },
        )

    resp = await client.post("/v1/chat/completions", json=body)
    return JSONResponse(content=resp.json(), status_code=resp.status_code)


async def proxy_models(cfg: Config) -> JSONResponse:
    client = _get_client(cfg)
    resp = await client.get("/v1/models")
    return JSONResponse(content=resp.json(), status_code=resp.status_code)
