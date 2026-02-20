# Azure DevOps Self-Hosted Agent (Docker)

A Docker-based Azure DevOps self-hosted agent with built-in Docker support for running containerized workloads in your pipelines.

## Overview

This container runs Microsoft's Azure DevOps Agent on Ubuntu 24.04 with the following features:

- **Self-Hosted Agent**: Run Azure DevOps pipelines on your own infrastructure
- **Docker-in-Docker (DinD)**: Build and run Docker containers within your pipeline jobs
- **Pre-installed Tools**: Git, PowerShell, curl, jq, and Docker CLI
- **Easy Setup**: Simple environment-based configuration via `.env` file

## Prerequisites

- Docker and Docker Compose installed on your host
- An Azure DevOps organization and project
- An Azure DevOps Personal Access Token (PAT) with sufficient permissions
- A private Azure DevOps agent pool (or use the `Default` pool)

## Quick Start

### 1. Generate a PAT Token

1. Go to [Azure DevOps](https://dev.azure.com)
2. Click your profile icon (top right) → **Personal access tokens**
3. Click **New Token** and configure:
   - **Name**: Give it a descriptive name (e.g., "Docker Agent")
   - **Organization**: Select your organization
   - **Expiration**: Set appropriate expiration (90 days recommended)
   - **Scopes**: Select **Agent Pools (read, manage)** at minimum
4. Click **Create** and copy the token immediately (you won't see it again)

### 2. Create `.env` File

Create a `.env` file in this directory with your Azure DevOps credentials:

```env
AZP_URL=https://dev.azure.com/{your-organization}
AZP_TOKEN={your-personal-access-token}
AZP_POOL=Default
AZP_AGENT_NAME=docker-agent-01
```

**Important Security Notes:**
- ⚠️ **Never commit the `.env` file to version control** — it contains your PAT token
- Restrict file permissions: `chmod 600 .env`
- Rotate your PAT token regularly
- Use a dedicated token for this agent only

### 3. Update compose.yaml

Edit the `compose.yaml` file to match your Azure DevOps organization:

```yaml
environment:
  AZP_URL: https://dev.azure.com/{your-organization}
  AZP_POOL: Default  # Change if using a different pool
  AZP_AGENT_NAME: docker-agent-01
```

### 4. Start the Agent

```bash
docker-compose up -d
```

Monitor the startup:

```bash
docker-compose logs -f azdo-agent
```

You should see messages about Docker starting and the agent configuring. The agent will register with your Azure DevOps organization.

## Verification

1. In Azure DevOps, go to **Project Settings** → **Agent pools**
2. Select your agent pool (e.g., `Default`)
3. You should see your new agent listed with a green status (online)

## Configuration Options

All configuration is done via environment variables:

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `AZP_URL` | Yes | - | Azure DevOps organization URL (e.g., https://dev.azure.com/myorg) |
| `AZP_TOKEN` | Yes | - | Personal Access Token (from `.env` file) |
| `AZP_POOL` | No | `Default` | Agent pool name |
| `AZP_AGENT_NAME` | No | Container hostname | Display name for this agent |

## Using the Agent in Pipelines

Once registered, reference the agent pool in your `azure-pipelines.yml`:

```yaml
trigger:
  - main

pool:
  name: Default
  demands:
    - agent.name -equals docker-agent-01

jobs:
  - job: BuildWithDocker
    steps:
      - script: docker -v
        displayName: Check Docker version
      - script: docker build -t myimage:latest .
        displayName: Build Docker image
```

## Updating the Agent Version

To update to a newer agent version, edit the `Dockerfile` and change the version number in this line:

```dockerfile
RUN curl -L https://download.agent.dev.azure.com/agent/X.XXX.X/vsts-agent-linux-x64-X.XXX.X.tar.gz \
    | tar -xz
```

Check [Azure Pipelines Agent releases](https://github.com/microsoft/azure-pipelines-agent/releases) for the latest version.

## Troubleshooting

### Agent fails to register
- Verify `AZP_URL` is correct and accessible
- Check that `AZP_TOKEN` is valid and not expired
- Ensure the token has the required scopes (Agent Pools: read, manage)
- Check logs: `docker-compose logs azdo-agent`

### Docker commands fail in jobs
- The container uses Docker-in-Docker with `vfs` storage driver
- Some advanced Docker features may not be available
- Check container logs for Docker daemon startup issues

### Container exits immediately
- Verify all required environment variables are set in `.env`
- Check that the `.env` file is in the same directory as `compose.yaml`
- Review Docker daemon logs: `docker-compose logs azdo-agent`

## Cleanup

To remove the agent and clean up:

```bash
# Stop and remove the container
docker-compose down

# Remove the agent from Azure DevOps (optional)
# The agent will be marked as offline after 30 days of inactivity
```

## Security Considerations

- **Token Management**: Treat the PAT token like a password. Rotate periodically.
- **Privileged Mode**: This container runs in privileged mode to support Docker-in-Docker.
- **Network Access**: Ensure the container has network access to your Azure DevOps organization.
- **Resource Limits**: Consider adding memory and CPU limits in `compose.yaml` for production use.

## Advanced Configuration

### Add Resource Limits

```yaml
services:
  azdo-agent:
    # ... other config ...
    deploy:
      resources:
        limits:
          cpus: '2'
          memory: 4G
        reservations:
          cpus: '1'
          memory: 2G
```

### Mount Docker Socket (Alternative to DinD)

Uncomment the volume in `compose.yaml` to use the host's Docker daemon instead of DinD:

```yaml
volumes:
  - /var/run/docker.sock:/var/run/docker.sock
```

This shares the host Docker daemon but uses fewer resources.

## References

- [Azure Pipelines Agents Documentation](https://docs.microsoft.com/en-us/azure/devops/pipelines/agents/agents?view=azure-devops)
- [Azure DevOps PAT Documentation](https://docs.microsoft.com/en-us/azure/devops/organizations/accounts/use-personal-access-tokens-to-authenticate?view=azure-devops)
- [Azure Pipelines Agent GitHub](https://github.com/microsoft/azure-pipelines-agent)

## License

This configuration is provided as-is for use with Azure DevOps. Refer to the Azure Pipelines Agent terms of service.
