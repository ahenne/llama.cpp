FROM node:24-trixie-slim
# trixie statt bookworm: openjdk-25-jdk-headless gibt es nur in trixie
# (25.0.5.1+2~deb13u1 — dieselbe Version wie auf deinem Host).
# procps: REA-Hard-Voraussetzung auf Linux (ps). curl/unzip: für die Downloads unten.
# REA-Binary-Toolchain (alles „caller-supplied" laut REA-Docs):
#   binutils (objdump/readelf/strings), gdb (Debug-Sessions, Linux-only), file (Magic-Bytes),
#   radare2 (Disassembler/Debugger), python3-pwntools (ELF-Layout, Recorded Crashes),
#   binwalk (Firmware-Extraktion), tshark (Recorded Packets; prlimit kommt mit util-linux).

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
       procps openjdk-25-jdk-headless bash ca-certificates git ripgrep curl unzip \
       binutils gdb file radare2 python3-pwntools binwalk tshark \
  && rm -rf /var/lib/apt/lists/*

# Cache-Buster: Sobald sich der Wert dieses ARGs ändert, werden ALLE Layer darunter neu gebaut.
# build-pi-docker.sh setzt ihn automatisch auf $(date +%s) -> bei jedem Build
# werden pi, rea und beide jadx-Komponenten frisch von GitHub/npm geholt.
ARG CACHEBUST=0

# pi + rea; rea landet unter /usr/local/bin/rea.
# --ignore-scripts: übersprungen wird nur das Frida-Postinstall (Prebuilt-Core-Download);
# das Binding wird unten separat in der gepinnten Version nachgezogen.
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent rea-agents

# Frida-Binding für REAs Runtime-Instrumentation (MCP-Tools list_frida_devices,
# start_frida_session, …). Version an REAs optionalem Pin angeglichen
# (rea-agents optionalDependencies.frida = 17.31.1, entspricht Frida Core 17.31.1).
RUN npm install -g frida@17.31.1

# jadx-CLI: neuestes Release von GitHub (nur für direkte Nutzung; REA selbst nimmt das JAR unten).
RUN set -e; \
  meta=$(curl -fsSL https://api.github.com/repos/skylot/jadx/releases/latest); \
  url=$(printf '%s' "$meta" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const j=JSON.parse(s);const a=j.assets.find(x=>x.name==="jadx-"+j.tag_name.slice(1)+".zip");if(!a)process.exit(1);console.log(a.browser_download_url)})'); \
  curl -fsSL "$url" -o /tmp/jadx.zip; \
  unzip -q /tmp/jadx.zip -d /opt/jadx; \
  rm /tmp/jadx.zip; \
  ln -s /opt/jadx/bin/jadx /usr/local/bin/jadx

# REA-gepinnte jadx-Engine (Ziel von REA_JADX_MCP_JAR in mcp.json):
# ebenfalls newest Release; SHA-256-Verifikation gegen den Digest, den GitHub
# für das Asset selbst ausweist (kein fester Pin möglich, wenn latest gebaut wird).
RUN set -e; \
  meta=$(curl -fsSL https://api.github.com/repos/1013503897/jadx-headless-mcp/releases/latest); \
  set -- $(printf '%s' "$meta" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const j=JSON.parse(s);const v=j.tag_name.slice(1);const a=j.assets.find(x=>x.name==="jadx-headless-mcp-"+v+"-all.jar");if(!a)process.exit(1);console.log(j.tag_name,a.digest)})'); \
  tag=$1; sha=${2#sha256:}; \
  curl -fsSL "https://github.com/1013503897/jadx-headless-mcp/releases/download/$tag/jadx-headless-mcp-${tag#v}-all.jar" -o /opt/jadx-headless-mcp.jar; \
  echo "$sha  /opt/jadx-headless-mcp.jar" | sha256sum -c -

# Ghidra: nativer Dekompilier-Provider für REA unter Linux x64 (Hopper/IDA/Kuna sind
# kommerziell bzw. macOS). REA braucht Ghidra >= 12.2 und ein 64-bit-JDK im von
# Ghidra deklarierten Bereich (Bridge verifiziert mit Ghidra 12.2 + JDK 25 —
# openjdk-25 ist oben schon installiert). Neuestes Release via GitHub-API.
RUN set -e; \
  meta=$(curl -fsSL https://api.github.com/repos/NationalSecurityAgency/ghidra/releases/latest); \
  url=$(printf '%s' "$meta" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const j=JSON.parse(s);const a=j.assets.find(x=>x.name.endsWith(".zip")&&x.browser_download_url.includes("_PUBLIC"));if(!a)process.exit(1);console.log(a.browser_download_url)})'); \
  curl -fsSL "$url" -o /tmp/ghidra.zip; \
  unzip -q /tmp/ghidra.zip -d /opt; \
  rm /tmp/ghidra.zip; \
  ln -sfn "$(find /opt -maxdepth 1 -type d -name 'ghidra_*_PUBLIC' | head -1)" /opt/ghidra
ENV GHIDRA_INSTALL_DIR=/opt/ghidra

# Startup: erst pi + Extensions aktualisieren, dann pi starten.
# Exec-Form + exec => pi wird PID 1 und bekommt SIGTERM/SIGINT direkt
# (kein sh-Zwischenprozess, die zwei alten update-Aufrufe fallen als
# `pi update --all` zusammen). "$@" reicht `docker run`-Argumente durch.
COPY <<'EOF' /usr/local/bin/pi-entrypoint.sh
#!/usr/bin/env bash
set -e
pi update --all || echo "WARNUNG: pi update fehlgeschlagen — starte mit installierter Version" >&2
exec pi --continue "$@"
EOF
RUN chmod +x /usr/local/bin/pi-entrypoint.sh

WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/pi-entrypoint.sh"]