FROM jenkins/jenkins:lts-jdk17

USER root

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    python3 python3-venv docker-cli \
    curl unzip ca-certificates && \
    rm -rf /var/lib/apt/lists/*

RUN ARCH=$(dpkg --print-architecture) && \
    case "$ARCH" in \
      amd64) AWS_ARCH="x86_64" ;; \
      arm64) AWS_ARCH="aarch64" ;; \
      *) exit 1 ;; \
    esac && \
    curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-${AWS_ARCH}.zip" -o /tmp/awscliv2.zip && \
    unzip -q /tmp/awscliv2.zip -d /tmp && \
    /tmp/aws/install && \
    rm -rf /tmp/aws /tmp/awscliv2.zip


ARG KUBECTL_VERSION=v1.35.9
ARG HELM_VERSION=v3.22.1

RUN set -eux; \
    ARCH="$(dpkg --print-architecture)"; \
    curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl" -o /tmp/kubectl; \
    curl -fsSL "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl.sha256" -o /tmp/kubectl.sha256; \
    cd /tmp; \
    echo "$(cat kubectl.sha256)  kubectl" | sha256sum -c -; \
    install -m 0755 kubectl /usr/local/bin/kubectl; \
    rm -f kubectl kubectl.sha256

RUN set -eux; \
    ARCH="$(dpkg --print-architecture)"; \
    FILE="helm-${HELM_VERSION}-linux-${ARCH}.tar.gz"; \
    cd /tmp; \
    curl -fsSL "https://get.helm.sh/${FILE}" -o "${FILE}"; \
    curl -fsSL "https://get.helm.sh/${FILE}.sha256sum" -o "${FILE}.sha256sum"; \
    sha256sum -c "${FILE}.sha256sum"; \
    tar -xzf "${FILE}"; \
    install -m 0755 "linux-${ARCH}/helm" /usr/local/bin/helm; \
    rm -rf "${FILE}" "${FILE}.sha256sum" "linux-${ARCH}"

USER jenkins
