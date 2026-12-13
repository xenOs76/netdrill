ARG ALPINE_VERSION=3.25.0@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc
ARG OS76_APK_REPO=https://repo.os76.xyz/apk/
ARG OS76_APK_PUB_URL=https://repo.os76.xyz/keys/repo@os76.xyz.rsa.pub
ARG OS76_APK_PUB_SHA256=a0f1693bc65e0d5291a7c0612484d07f105cc7847264ff59ba35b177808e576a
ARG OS76_MLDSA_PUB_URL=https://repo.os76.xyz/keys/os76-repo.mldsa87.pub
ARG OS76_MLDSA_PUB_SHA256=3b711542234acbfdae3723ffe9ce5769d1d2066e79cf5e6a014c2bef8e7a6ae9

# Builder stage
FROM alpine:${ALPINE_VERSION} AS builder

ARG OS76_APK_REPO
ARG OS76_APK_PUB_URL
ARG OS76_APK_PUB_SHA256
ARG OS76_MLDSA_PUB_URL
ARG OS76_MLDSA_PUB_SHA256

# Install base Alpine packages, validate OS76 APK repo (RSA256 + ML-DSA-87), and install OS76 tools
RUN --mount=type=bind,source=scripts/setup-os76-apk-repo.sh,target=/tmp/setup-os76-apk-repo.sh,readonly \
  set -ex \
  && sh /tmp/setup-os76-apk-repo.sh \
  && apk update \
  && apk upgrade \
  && apk add --no-cache \
  !fzf-bash-plugin \
  aws-probe \
  bash \
  bash-completion \
  bind-tools \
  curl \
  direnv \
  doggo \
  eza \
  fzf \
  https-wrench \
  iperf3 \
  iputils \
  jq \
  openssl \
  starship \
  wget \
  zellij-bash-completion \
  zoxide \
  zoxide-bash-completion \
  && rm -rf \
  /usr/share/doc \
  /usr/share/man \
  /usr/share/info \
  /var/cache/apk/*

RUN https-wrench --version \
  && aws-probe -v

# Customize bash with local settings
COPY ./config/dotDirenvTemplate /etc/dotDirenvTemplate
COPY ./config/starship.toml /etc/starship.toml

RUN mkdir -p /sample-configs/direnv-templates /etc/zellij
COPY ./config/direnv-templates /sample-configs/direnv-templates
COPY ./config/zellij/config.kdl /etc/zellij/config.kdl

COPY ./config/bashrc_local /etc/bashrc_local
RUN echo 'source /etc/bashrc_local' >> /etc/bash/bashrc-local.sh

# Final squashed stage (eliminates duplicate overwritten files across layers)
FROM scratch

ARG LABEL_CREATED
ARG LABEL_DESCRIPTION
ARG LABEL_REVISION
ARG LABEL_SOURCE

LABEL org.opencontainers.image.authors="xeno@os76.xyz"
LABEL org.opencontainers.image.created=$LABEL_CREATED
LABEL org.opencontainers.image.description="NetDrill is a Docker image designed for network troubleshooting within Kubernetes clusters"
LABEL org.opencontainers.image.licenses="MIT"
LABEL org.opencontainers.image.revision=$LABEL_REVISION
LABEL org.opencontainers.image.source=$LABEL_SOURCE
LABEL org.opencontainers.image.title="NetDrill"

# hadolint ignore=DL3067
COPY --from=builder / /

WORKDIR /root

ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ENV STARSHIP_CONFIG=/etc/starship.toml
ENV ZELLIJ_CONFIG_DIR=/etc/zellij

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 CMD ["/bin/true"]

CMD ["/bin/bash"]
