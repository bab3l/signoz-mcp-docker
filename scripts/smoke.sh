#!/usr/bin/env bash
# Start the image with the given extra `docker run` args and wait for the
# liveness (/livez) and readiness (/readyz, legacy /healthz) probes.
# Usage: scripts/smoke.sh <container-name> [docker run args...]
set -euo pipefail

name=$1
shift
image=${IMAGE:-signoz-mcp-server:test}
port=${PORT:-8000}

cleanup() { docker rm -f "$name" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker run -d --name "$name" -e TRANSPORT_MODE=http -e MCP_SERVER_PORT=8000 \
  -p "127.0.0.1:${port}:8000" "$@" "$image" >/dev/null

wait_for() {
  local path=$1 tries=$2
  for _ in $(seq 1 "$tries"); do
    if [ "$(docker inspect -f '{{.State.Running}}' "$name")" != "true" ]; then
      echo "container exited before ${path} was ready"
      docker logs "$name"
      return 1
    fi
    if curl -fsS "http://127.0.0.1:${port}${path}" 2>/dev/null | grep -qx ok; then
      echo "${path} ok"
      return 0
    fi
    sleep 1
  done
  echo "${path} not ok after ${tries}s"
  docker logs "$name"
  return 1
}

wait_for /livez 30
# The embedded docs index is built at startup before readiness turns green.
wait_for /readyz 120
wait_for /healthz 5
