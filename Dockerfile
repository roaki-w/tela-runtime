# Lightweight generic runtime image for standalone `tela` binary on Linux x86_64 GPU hosts.
# Generic CUDA base runtime for standalone tela CLI only.
# Base: NVIDIA CUDA 12.4.1 base (Ubuntu 22.04 / glibc 2.35)
# Replaces 3.73 GB PyTorch runtime image since `tela` is a standalone Rust/CUDA binary.
FROM nvidia/cuda:12.4.1-base-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=compute,utility \
    TELA_OVERWRITE=1 \
    PATH="/usr/local/bin:/root/.local/bin:${PATH}"

RUN apt-get update -qq \
    && apt-get install -y -qq --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        aria2 \
        ffmpeg \
        libgomp1 \
        openssh-server \
        procps \
        python3 \
        tar \
        gzip \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/run/sshd /root/.ssh

# Pre-install standalone `tela` binary at image build time (0s cold install)
RUN curl -fsSL https://raw.githubusercontent.com/sfumato-ai/tela/main/install.sh | sh \
    && TELA_BIN="$(command -v tela || echo "/root/.local/bin/tela")" \
    && test -x "${TELA_BIN}" \
    && if [ "${TELA_BIN}" != "/usr/local/bin/tela" ]; then ln -sf "${TELA_BIN}" /usr/local/bin/tela; fi \
    && /usr/local/bin/tela --version \
    && (ldd "$(readlink -f /usr/local/bin/tela)" || true) \
    && ffmpeg -version | head -n 1 \
    && aria2c --version | head -n 1 \
    && python3 --version

CMD ["sleep", "infinity"]
