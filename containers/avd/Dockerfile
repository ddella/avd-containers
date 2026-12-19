# syntax=docker/dockerfile:1
ARG PYTHON_VERSION=3.14
FROM python:${PYTHON_VERSION}-slim-trixie

# pipefail, so a failed download in a pipe (curl | tar) stops the build
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# set labels
# The labels that change on every build (created, version) are set at the end of this file,
# so they don't invalidate the build cache of the layers below.
LABEL org.opencontainers.image.title="AVD container"
LABEL org.opencontainers.image.description="Personal community image with Arista AVD pre-installed. Not affiliated with or supported by Arista Networks."
LABEL org.opencontainers.image.authors="Daniel Della-Noce"
LABEL org.opencontainers.image.vendor="Daniel Della-Noce"
LABEL org.opencontainers.image.url="https://github.com/ddella/avd-containers"
LABEL org.opencontainers.image.source="https://github.com/ddella/avd-containers"
LABEL org.opencontainers.image.documentation="https://github.com/ddella/avd-containers"
LABEL org.opencontainers.image.licenses="Apache-2.0"
# PYTHON_VERSION is set by the python base image to the exact release, e.g. 3.14.10
LABEL io.github.ddella.avd.python_version=${PYTHON_VERSION}
LABEL io.github.ddella.avd.license_terms="https://github.com/aristanetworks/avd/blob/devel/LICENSE"
# VS Code settings: the remote user, the script that starts sshd and the extensions to install.
LABEL devcontainer.metadata='[{"remoteUser":"avd"},{"entrypoint":"/usr/local/share/ssh-init.sh"},{"customizations":{"vscode":{"extensions":["ms-python.python","ms-python.vscode-pylance","mechatroner.rainbow-csv","oderwat.indent-rainbow","pomdtr.excalidraw-editor"]}}}]'

# set ANSIBLE_CONFIG to ansible.cfg in local directory
# this is required to address Ansible ignoring config in a world writable directory
# on Codespaces, Gitlab Runner, etc.
ENV ANSIBLE_CONFIG="ansible.cfg"
ENV PATH=$PATH:/home/avd/.local/bin
ENV PYTHONWARNINGS="ignore:DSA is deprecated"

# Force Python/requests to use the OS trust store instead of its own built-in one
# ENV REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
# ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt

# Install tools, then create the avd user and configure sshd.
# The SSH host keys made by the openssh-server package are removed: ssh-init.sh creates new ones
# when the container starts, so containers don't share the same private host keys.
RUN apt-get -o Acquire::Retries=3 update \
    && DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=3 upgrade -y --no-install-recommends \
    && DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
    make \
    git \
    # xz-utils required for docker import to work
    xz-utils \
    zsh \
    sudo \
    openssh-client \
    openssh-server \
    curl \
    jq \
    less \
    nano \
    vim-tiny \
    procps \
    iproute2 \
    lsof \
    htop \
    tree \
    rsync \
    unzip \
    && PYTHONDONTWRITEBYTECODE=1 pip install --no-cache-dir --no-compile --upgrade pip \
    && groupadd -g 1000 avd \
    && groupadd -f ssh \
    && useradd -m -u 1000 -g 1000 -G ssh -s /bin/zsh avd \
    && echo "avd ALL=(root) NOPASSWD:ALL" > /etc/sudoers.d/avd \
    && chmod 0440 /etc/sudoers.d/avd \
    && printf 'Port 2222\n' > /etc/ssh/sshd_config.d/10-avd.conf \
    && rm -f /etc/ssh/ssh_host_* \
    && rm -rf /var/lib/apt/lists/* \
    && rm -Rf /usr/share/doc && rm -Rf /usr/share/man \
    && apt-get clean

# Add entrypoint script and the script that starts sshd.
COPY --chmod=0755 ./entrypoint.sh /bin/entrypoint.sh
COPY --chmod=0755 ./ssh-init.sh /usr/local/share/ssh-init.sh

# Switch user to avd otherwise Ansible will be installed as root.
USER avd

# Oh My Zsh commit to install. Update it to get a newer Oh My Zsh:
#   git ls-remote https://github.com/ohmyzsh/ohmyzsh.git HEAD
ARG OHMYZSH_COMMIT=00c141115932577ef6b619e18e9238bf3ffdb283

# Install Oh My Zsh with only the git plugin.
# 👉 Do NOT remove the line below 👈
# hadolint ignore=SC2016
RUN mkdir ~/.oh-my-zsh \
    && curl -fsSL --retry 3 --retry-all-errors --retry-delay 15 \
        "https://github.com/ohmyzsh/ohmyzsh/archive/${OHMYZSH_COMMIT}.tar.gz" \
        | tar -xz --strip-components=1 -C ~/.oh-my-zsh \
    && find ~/.oh-my-zsh/plugins -mindepth 1 -maxdepth 1 ! -name git -exec rm -rf {} + \
    && printf '%s\n' 'export ZSH="$HOME/.oh-my-zsh"' 'ZSH_THEME="devcontainers"' 'plugins=(git)' \
        "zstyle ':omz:update' mode disabled" 'source $ZSH/oh-my-zsh.sh' > ~/.zshrc \
    && echo 'source $HOME/.profile' > ~/.zprofile

# AVD release to install
ARG AVD_VERSION=v6.5.0
LABEL io.github.ddella.avd.version=${AVD_VERSION}

# Clone the AVD release once (GitHub downloads sometimes fail with "connection reset", so retry
# up to 3 times), then install pyavd and the arista.avd collection from that same clone.
RUN for i in 1 2 3; do \
        git clone --quiet --depth 1 --branch "${AVD_VERSION}" \
            https://github.com/aristanetworks/avd.git /tmp/avd \
            && break; \
        rm -rf /tmp/avd; \
        [ "$i" -eq 3 ] && exit 1; \
        echo "git clone failed (attempt $i), retrying in 15s..." >&2; \
        sleep 15; \
    done \
    && pip install --user --no-cache-dir --upgrade "/tmp/avd/python-avd[ansible]" certifi \
    && ansible-galaxy collection install /tmp/avd/ansible_collections/arista/avd \
    && pip check \
    && rm -rf /tmp/avd ~/.cache ~/.ansible/galaxy_cache \
        ~/.ansible/collections/ansible_collections/*/*/tests \
        ~/.local/lib/python3*/site-packages/ansible_test \
        ~/.local/bin/ansible-test

# Add the prompt theme from the devcontainers common-utils feature.
COPY --chown=avd:avd ./devcontainers.zsh-theme /home/avd/.oh-my-zsh/custom/themes/devcontainers.zsh-theme

# Labels that change on every build, set last to keep the layers above cached.
# RFC3339 time to set label
ARG RFC3339_TIMESTAMP
# Image version will be set by the build workflow
ARG IMAGE_VERSION
LABEL org.opencontainers.image.created=${RFC3339_TIMESTAMP}
LABEL org.opencontainers.image.version=${IMAGE_VERSION}

# Use ENTRYPOINT instead of CMD to ensure that entryscript is always executed.
ENTRYPOINT [ "/bin/entrypoint.sh" ]
