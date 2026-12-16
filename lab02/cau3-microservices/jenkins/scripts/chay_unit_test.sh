#!/usr/bin/env bash
set -euo pipefail

dich_vu="$1"
thu_muc="$WORKSPACE/cau3-microservices/services/$dich_vu"

docker run --rm \
  --user "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -v "$thu_muc:$thu_muc" \
  -w "$thu_muc" \
  "${PYTHON_IMAGE:-python:3.12-slim}" \
  sh -c 'python -m venv /tmp/venv \
    && /tmp/venv/bin/pip install --quiet --disable-pip-version-check -r requirements.txt -r requirements-test.txt \
    && /tmp/venv/bin/pytest'
