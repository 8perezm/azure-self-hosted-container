#!/bin/bash
set -e

echo "Starting Docker daemon..."
mkdir -p /var/run/docker
dockerd --storage-driver=vfs > /var/log/dockerd.log 2>&1 &
DOCKERD_PID=$!

echo "Waiting for Docker to be ready..."
MAX_ATTEMPTS=30
ATTEMPT=0
until docker info >/dev/null 2>&1 || [ $ATTEMPT -ge $MAX_ATTEMPTS ]; do
  sleep 1
  ATTEMPT=$((ATTEMPT + 1))
  echo "Docker check attempt $ATTEMPT/$MAX_ATTEMPTS"
done

if ! docker info >/dev/null 2>&1; then
  echo "Docker failed to start. Logs:"
  cat /var/log/dockerd.log
  exit 1
fi

echo "Docker is ready!"

if [ -z "$AZP_URL" ]; then
  echo "AZP_URL missing"
  exit 1
fi

if [ -z "$AZP_TOKEN" ]; then
  echo "AZP_TOKEN missing"
  exit 1
fi

AZP_POOL=${AZP_POOL:-Default}
AZP_AGENT_NAME=${AZP_AGENT_NAME:-$(hostname)}

echo "Switching to azpuser..."

# Export variables for azpuser
export AZP_URL AZP_TOKEN AZP_POOL AZP_AGENT_NAME

# Switch to azpuser for agent configuration and execution
# Using unquoted EOF so variables are interpolated in root shell before passing to su
su - azpuser << EOF
cd /azp

# Set environment variables
export AZP_URL="$AZP_URL"
export AZP_TOKEN="$AZP_TOKEN"
export AZP_POOL="$AZP_POOL"
export AZP_AGENT_NAME="$AZP_AGENT_NAME"

cleanup() {
  echo "Removing agent..."
  ./config.sh remove --unattended --auth pat --token "$AZP_TOKEN" || true
}
trap cleanup EXIT

echo "Configuring agent..."

./config.sh \
  --unattended \
  --url "$AZP_URL" \
  --auth pat \
  --token "$AZP_TOKEN" \
  --pool "$AZP_POOL" \
  --agent "$AZP_AGENT_NAME" \
  --acceptTeeEula \
  --replace

echo "Starting agent..."
./run.sh
EOF