docker run --rm -it \
  --network host \
  -e ANTHROPIC_API_KEY \
  -v "$PWD:/workspace" \
  -v ~/.pi/agent:/root/.pi/agent \
  pi-sandbox
