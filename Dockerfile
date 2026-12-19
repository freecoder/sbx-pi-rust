FROM docker/sandbox-templates:shell

USER root

### Ubuntu Packages ###
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends \
    build-essential \
    fd-find \
    ripgrep \
    btop \
    git \
    vim \
    python3 \
    python3-pip \
    python3-venv \
    cmake \
    clang \
    lld \
    llvm \
    locales \
    pandoc \
    imagemagick \
    libgtk-3-0t64 \
    libpcap-dev \
    && /usr/bin/ln -sf /usr/bin/fdfind /usr/local/bin/fd \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

### CodeGraph ###
RUN npm install -g @colbymchenry/codegraph

### Playwright (global package) ###
RUN npm install -g playwright@latest

WORKDIR /home/agent
USER agent

### Rust ###
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y && \
    /home/agent/.cargo/bin/rustup target add \
    x86_64-unknown-linux-gnu \
    x86_64-unknown-linux-musl \
    wasm32-unknown-unknown \
    wasm32-wasip1 && \
    /home/agent/.cargo/bin/rustup component add rustfmt clippy rust-analyzer rust-src && \
    /home/agent/.cargo/bin/rustup set default-host x86_64-unknown-linux-gnu && \
    /home/agent/.cargo/bin/cargo install --git https://github.com/rust-lang/mdBook.git mdbook

### Pi.Dev ###
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent

### Playwright (Chromium browser as agent) ###
RUN npx playwright install --with-deps chromium

### Amend PATH
ENV PATH="/home/agent/.local:$PATH"
ENV PATH="/home/agent/.local/bin:$PATH"
ENV PATH="/home/agent/.cargo/bin:$PATH"

ENTRYPOINT ["pi"]
