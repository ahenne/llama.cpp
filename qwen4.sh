#!/usr/bin/env bash
set -euo pipefail

MODEL_PATH="${HOME}/models/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
# -ot per_layer_token_embd=CPU wenn kompletter MoE-Backbone + MTP auf der RTX 3090, nur die Engram-Tabelle per_layer_token_embd im 64-GB-RAM
exec llama serve \
  -m "${MODEL_PATH}" \
  --alias "Qwen4-35B-A3B-UD-Q4_K_XL" \
  -ngl 99 \
  --load-mode none \
  -ot "per_layer_token_embd=CPU,blk\.(3[4-9])\.ffn_.*_exps=CPU" \
  --spec-type draft-mtp \
  --spec-draft-n-max 3 \
  --parallel 1 \
  --cache-reuse 256 \
  -fa on \
  --jinja \
  -c 131072 \
  -b 4096 \
  -ub 1024 \
  -ctk q8_0 \
  -ctv q8_0 \
  --temp 1.0 \
  --top-p 0.95 \
  --top-k 20 \
  --min-p 0.0 \
  --host 0.0.0.0 \
  --threads 8 \
  --port 8080
