FROM node:24-trixie-slim
# trixie statt bookworm: openjdk-25-jdk-headless gibt es nur in trixie
# (25.0.5.1+2~deb13u1 — dieselbe Version wie auf deinem Host).
# procps: REA-Hard-Voraussetzung auf Linux (ps). curl/unzip: für die Downloads unten.

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
       procps openjdk-25-jdk-headless bash ca-certificates git ripgrep curl unzip \
  && rm -rf /var/lib/apt/lists/*

# pi + rea; rea landet unter /usr/local/bin/rea.
# --ignore-scripts: Frida-Binding wird übersprungen (nur Dynamic Instrumentation), Kern-JADX/STATIK laufen.
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent rea-agents

# jadx-CLI 1.5.7 (nur für direkte Nutzung; REA selbst nimmt das JAR unten)
RUN curl -fsSL https://github.com/skylot/jadx/releases/download/v1.5.7/jadx-1.5.7.zip -o /tmp/jadx.zip \
  && unzip -q /tmp/jadx.zip -d /opt/jadx \
  && rm /tmp/jadx.zip \
  && ln -s /opt/jadx/bin/jadx /usr/local/bin/jadx

# REA-gepinnte jadx-Engine (Ziel von REA_JADX_MCP_JAR in mcp.json), SHA-256 gegen REA-Pin
RUN curl -fsSL https://github.com/1013503897/jadx-headless-mcp/releases/download/v0.7.1/jadx-headless-mcp-0.7.1-all.jar -o /opt/jadx-headless-mcp.jar \
  && echo "6e5eacf500b64292bfb73c49797c1958f6ee44646e43e868039ae7feb573ff75  /opt/jadx-headless-mcp.jar" | sha256sum -c -

WORKDIR /workspace
ENTRYPOINT pi update && pi update --extensions && pi --continue
