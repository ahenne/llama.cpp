# RE an Host-Prozessen: PID-Isolation aus und ptrace auf Host-Prozesse erlaubt.
# Vorsicht: gibt dem Container vollen Zugriff auf den Host-Speicher.
docker run --rm -it \
  --pid=host --cap-add=SYS_PTRACE \
  --network host \
  -e ANTHROPIC_API_KEY \
  -v "$PWD:/workspace" \
  -v ~/.pi/agent:/root/.pi/agent \
  pi-sandbox