FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    software-properties-common \
    && add-apt-repository ppa:git-core/ppa -y \
    && apt-get update && apt-get install -y \
    curl \
    jq \
    git \
    ca-certificates \
    libicu70 \
    libkrb5-3 \
    zlib1g \
    libssl3 \
    wget \
    apt-transport-https \
    && curl -fsSL https://download.docker.com/linux/ubuntu/gpg | apt-key add - \
    && add-apt-repository "deb [arch=amd64] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    && apt-get update && apt-get install -y docker-ce docker-ce-cli containerd.io \
    && rm -rf /var/lib/apt/lists/*

# Install PowerShell
RUN apt-get update && \
    wget -q https://packages.microsoft.com/config/ubuntu/22.04/packages-microsoft-prod.deb && \
    dpkg -i packages-microsoft-prod.deb && \
    rm packages-microsoft-prod.deb && \
    apt-get update && \
    apt-get install -y powershell && \
    rm -rf /var/lib/apt/lists/*

# Create agent user (required)
RUN useradd -m azpuser && \
    usermod -aG docker azpuser

WORKDIR /azp

# Download agent
RUN curl -L https://download.agent.dev.azure.com/agent/4.268.0/vsts-agent-linux-x64-4.268.0.tar.gz \
    | tar -xz

COPY start.sh .
RUN chmod +x start.sh

# Fix permissions
RUN chown -R azpuser:azpuser /azp

# Run as root for dockerd startup
USER root

ENTRYPOINT ["./start.sh"]
