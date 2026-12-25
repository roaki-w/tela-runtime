# Lightweight generic runtime image for standalone `tela` binary on Linux x86_64 GPU hosts.
# Generic Ubuntu 22.04 base runtime with NVIDIA Container Toolkit env (no NVIDIA_REQUIRE_CUDA lock).
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=compute,utility \
    LD_LIBRARY_PATH="/usr/local/nvidia/lib:/usr/local/nvidia/lib64" \
    TELA_OVERWRITE=1 \
    PATH="/usr/local/bin:/root/.local/bin:/usr/local/nvidia/bin:/usr/local/cuda/bin:${PATH}"

WORKDIR /workspace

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
    && mkdir -p /var/run/sshd /root/.ssh /workspace

# Pre-install standalone `tela` binary at image build time (0s cold install) and verify all runtime tools
RUN curl -fsSL https://raw.githubusercontent.com/sfumato-ai/tela/main/install.sh | sh \
    && TELA_BIN="$(command -v tela || echo "/root/.local/bin/tela")" \
    && test -x "${TELA_BIN}" \
    && if [ "${TELA_BIN}" != "/usr/local/bin/tela" ]; then ln -sf "${TELA_BIN}" /usr/local/bin/tela; fi \
    && /usr/local/bin/tela --version \
    && REAL_TELA="$(readlink -f /usr/local/bin/tela)" \
    && ldd "${REAL_TELA}" \
    && ! ldd "${REAL_TELA}" | grep -q "not found" \
    && HELP_OUT="$(/usr/local/bin/tela render --help 2>&1)" \
    && for flag in --checkpoint --quant --sampler --shift --seed --size --frames --prompt --knots --steps --spark --first-frame --last-frame --ref --extend --audio --lora --cuda-graph --spectral; do \
        printf '%s\n' "${HELP_OUT}" | grep -q -- "${flag}" || { echo "MISSING_TELA_FLAG: ${flag}" >&2; exit 1; }; \
       done \
    && for bin in bash curl aria2c ffmpeg ffprobe python3 tar gzip timeout pkill stdbuf chpasswd sshd; do \
        command -v "${bin}" >/dev/null 2>&1 || { echo "MISSING_BIN: ${bin}" >&2; exit 1; }; \
       done \
    && sshd -t \
    && ffmpeg -version | head -n 1 \
    && aria2c --version | head -n 1 \
    && python3 --version

CMD ["/bin/bash"]
