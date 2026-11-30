FROM jenkins/jenkins:lts

USER root

# Tools needed by the pipeline: Node.js (tests), Docker CLI (build/push), kubectl (deploy)
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates gnupg docker-cli \
 && curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
 && apt-get install -y --no-install-recommends nodejs \
 && curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" \
 && chmod +x /usr/local/bin/kubectl \
 && rm -rf /var/lib/apt/lists/*

USER jenkins

# Plugins used by the Jenkinsfile
RUN jenkins-plugin-cli --plugins \
    workflow-aggregator \
    git \
    credentials-binding \
    plain-credentials \
    timestamper \
    pipeline-stage-view
