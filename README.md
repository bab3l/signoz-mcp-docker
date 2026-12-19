# signoz-mcp-docker

Docker images for [SigNoz/signoz-mcp-server](https://github.com/SigNoz/signoz-mcp-server), built from upstream **release tags** so you get reproducible binaries on **linux/amd64** and **linux/arm64** without installing Go locally. The upstream server already supports **streamable HTTP** MCP; this repo only packages it with HTTP as the default transport.

## Quickstart (GHCR)

Set `SIGNOZ_URL` and `SIGNOZ_API_KEY` from your SigNoz workspace ([API key](https://signoz.io/docs/ai/signoz-mcp-server/) in the SigNoz UI).

```bash
docker run --rm -it \
  -e SIGNOZ_URL=https://your-signoz-instance.com \
  -e SIGNOZ_API_KEY=your-api-key \
  -e TRANSPORT_MODE=http \
  -e MCP_SERVER_PORT=8000 \
  -p 8000:8000 \
  ghcr.io/<your-github-username>/signoz-mcp-docker:latest
```

MCP endpoint: `http://localhost:8000/mcp`

Unauthenticated probes:
- `/livez`: liveness (the process is answering HTTP).
- `/readyz`: readiness. It returns `503` until the embedded SigNoz docs index has been built at startup, which takes a few seconds. The image `HEALTHCHECK` uses this endpoint.
- `/healthz`: legacy alias for `/readyz`.

The docs index needs roughly 50 MiB of heap at steady state and up to about 200 MiB more while it builds. Size memory limits accordingly.

### Client config (URL only, credentials on the server)

```json
{
  "mcpServers": {
    "signoz": {
      "url": "http://localhost:8000/mcp"
    }
  }
}
```

If you prefer passing the API key from the client, omit `SIGNOZ_API_KEY` on the server and use client `headers` as described in the [upstream README](https://github.com/SigNoz/signoz-mcp-server).

### Multi-tenant mode (no `SIGNOZ_URL` on the server)

In HTTP mode the server refuses to start unless **`SIGNOZ_URL` or `SIGNOZ_INSTANCE_URL_ALLOWLIST`** is set. If clients choose their SigNoz instance themselves (`X-SigNoz-URL` header or OAuth), set an allowlist of the hosts they may use: exact hosts or wildcards, comma-separated. Any other host is refused with HTTP 403.

```bash
docker run --rm -it \
  -e SIGNOZ_INSTANCE_URL_ALLOWLIST='signoz.example.com,*.us.signoz.cloud' \
  -p 8000:8000 \
  ghcr.io/<your-github-username>/signoz-mcp-docker:latest
```

## Local development

1. Copy `.env.example` to `.env` and set `SIGNOZ_URL` / `SIGNOZ_API_KEY` when you want live tool calls.
2. Build and run:

```bash
docker compose up --build
```

3. Check readiness: `curl -fsS http://127.0.0.1:8000/readyz`

Optional: override the upstream tag used at build time (must match a [release tag](https://github.com/SigNoz/signoz-mcp-server/releases)):

```bash
SIGNOZ_MCP_REF=v1.2.0 docker compose build
```

The pinned tag lives in `.upstream-version`, and the `Dockerfile` and `docker-compose.yml` defaults match it (CI checks this). The publish workflow updates all three when a new upstream release appears.

## CI/CD

- **CI**: builds the image and runs `scripts/smoke.sh` in both modes (`SIGNOZ_URL`, and allowlist-only), checking `/livez`, `/readyz` and `/healthz`.
- **Docker Publish** — on pushes to `main`, on a weekly schedule, or via `workflow_dispatch`, builds multi-arch images and pushes to GHCR. The workflow also bumps `.upstream-version` when the latest GitHub release tag changes.

New repositories may need the GHCR package visibility set to **public** if you want anonymous `docker pull`.

## License

Packaging metadata and workflows in this repository are MIT unless noted otherwise. SigNoz MCP Server is licensed by its authors (see `THIRD_PARTY_NOTICES.md`).
