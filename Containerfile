FROM registry.fedoraproject.org/fedora:45

ENV COLORTERM=truecolor
ENV EDITOR=nvim

RUN dnf update -y && dnf install -y autoconf bat bind-utils bzip2 curl fzf gcc gdbm-devel git helm jq libffi-devel libyaml-devel make man ncurses-devel nvim openssl-devel patch perl-FindBin procps-ng rbenv readline-devel ripgrep rust tree yq zlib-ng-compat-devel zoxide zsh shellcheck xxd kubernetes1.37-client gh opentofu cargo

ARG TARGETARCH
ARG TALOSCTL_VERSION=v1.14.2
RUN case "${TARGETARCH:-amd64}" in \
        amd64) sha=c6c9552b0e5f767352c595fa1c0af4f186f697488646872955057d23990a66c4 ;; \
        arm64) sha=5b7119f9cc68c1e6dcd394564208a9ae417c5cc9e8e2585fa173082e53f5e6d7 ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    curl -fsSL -o /usr/local/bin/talosctl "https://github.com/siderolabs/talos/releases/download/${TALOSCTL_VERSION}/talosctl-linux-${TARGETARCH:-amd64}" && \
    echo "${sha}  /usr/local/bin/talosctl" | sha256sum -c - && \
    chmod 0755 /usr/local/bin/talosctl

ARG HELMFILE_VERSION=v1.8.6
RUN case "${TARGETARCH:-amd64}" in \
        amd64) sha=2018c1c2a9a5f113f298565ad65199bde2a9c8f9b417a5237d998e55a8fd157b ;; \
        arm64) sha=99badd01aeff4e0478e925f2d10c3307a4e9ce0630033c4a77629bdcaf27760d ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    tarball="/tmp/helmfile.tar.gz" && \
    curl -fsSL -o "${tarball}" "https://github.com/helmfile/helmfile/releases/download/${HELMFILE_VERSION}/helmfile_${HELMFILE_VERSION#v}_linux_${TARGETARCH:-amd64}.tar.gz" && \
    echo "${sha}  ${tarball}" | sha256sum -c - && \
    tar -xzf "${tarball}" -C /usr/local/bin helmfile && \
    chmod 0755 /usr/local/bin/helmfile && \
    rm -f "${tarball}"

RUN echo "claude ALL=(ALL) NOPASSWD: /usr/bin/dnf" > /etc/sudoers.d/claude

RUN useradd -m claude -s /usr/bin/zsh

USER claude

RUN sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"

RUN curl -fsSL https://claude.ai/install.sh | bash
RUN curl -LsSf https://astral.sh/uv/install.sh | sh
RUN rbenv init

ARG HELM_DIFF_VERSION=v3.15.15
RUN case "${TARGETARCH:-amd64}" in \
        amd64) sha=504e99410611daa70702362e1b10dc74929df8a912cb3f6b5d21d1ee9d0cb7d9 ;; \
        arm64) sha=fc046bf3c3f63a435741fe8c37a9d740dfa17ea7f5f0c2a9da2c0222bb4384e6 ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac && \
    tarball="/tmp/helm-diff.tgz" && \
    curl -fsSL -o "${tarball}" "https://github.com/databus23/helm-diff/releases/download/${HELM_DIFF_VERSION}/helm-diff-linux-${TARGETARCH:-amd64}.tgz" && \
    echo "${sha}  ${tarball}" | sha256sum -c - && \
    plugins="$(helm env HELM_PLUGINS)" && \
    mkdir -p "${plugins}" && \
    tar -xzf "${tarball}" -C "${plugins}" && \
    rm -f "${tarball}" && \
    helm diff version

WORKDIR /workspaces

CMD ["/usr/bin/zsh", "--login"]
