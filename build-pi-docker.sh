#!/usr/bin/env bash
# CACHEBUST invalidiert alle Layer nach dem ARG im Dockerfile ->
# pi, rea und jadx werden bei jedem Build neu gezogen.
docker build --pull \
  --build-arg CACHEBUST="$(date +%s)" \
  -t pi-sandbox -f Dockerfile .