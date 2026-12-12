# syntax=docker/dockerfile:1.7

# The official Linux jpackage contains x86_64 native code and a matching JRE.
# Do not advertise arm64 from the separate macOS arm64 asset.
ARG QUPATH_IMAGE_PLATFORM=linux/amd64
# Debian apt repositories remain live. Diagnose unavailable packages against this
# pinned base and the recorded inventory; do not disable version/hash/smoke gates.
# Adopting changed repository bytes requires a new reviewed candidate.

FROM --platform=$QUPATH_IMAGE_PLATFORM debian:12-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e AS novnc

ENV DEBIAN_FRONTEND=noninteractive

ARG NOVNC_VERSION=1.7.0
ARG NOVNC_SOURCE_SHA256=b1003a11b6e6e8d8f7f5e5586daae7f8ca651d8aee0aa155ff9ac841c48f52c6
ARG WEBSOCKIFY_VERSION=0.13.0
ARG WEBSOCKIFY_SOURCE_SHA256=b6413e364efd04f3c92ec8c17747e3c4adc20157c2ef1c5d019a26d944a46df8

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked set -eux; \
    rm -f /etc/apt/apt.conf.d/docker-clean; \
    echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache; \
    for i in 1 2 3 4 5; do \
      rm -rf /var/lib/apt/lists/*; \
      apt-get -o Acquire::Retries=5 -o Acquire::http::No-Cache=true update \
      && apt-get -o Acquire::Retries=5 -o Acquire::http::No-Cache=true install -y --no-install-recommends \
        ca-certificates curl \
      && break; \
      if [ "$i" = 5 ]; then exit 1; fi; \
      sleep $((i * 5)); \
    done; \
    curl --http1.1 -fL --retry 5 --retry-delay 5 --retry-all-errors \
      -o /tmp/novnc.tar.gz \
      "https://github.com/novnc/noVNC/archive/refs/tags/v${NOVNC_VERSION}.tar.gz"; \
    echo "${NOVNC_SOURCE_SHA256}  /tmp/novnc.tar.gz" | sha256sum -c -; \
    curl --http1.1 -fL --retry 5 --retry-delay 5 --retry-all-errors \
      -o /tmp/websockify.tar.gz \
      "https://github.com/novnc/websockify/archive/refs/tags/v${WEBSOCKIFY_VERSION}.tar.gz"; \
    echo "${WEBSOCKIFY_SOURCE_SHA256}  /tmp/websockify.tar.gz" | sha256sum -c -; \
    mkdir -p /opt; \
    tar -xzf /tmp/novnc.tar.gz -C /opt; \
    mv "/opt/noVNC-${NOVNC_VERSION}" /opt/noVNC; \
    tar -xzf /tmp/websockify.tar.gz -C /opt; \
    mv "/opt/websockify-${WEBSOCKIFY_VERSION}" /opt/websockify; \
    rm -f /tmp/novnc.tar.gz /tmp/websockify.tar.gz; \
    rm -rf /var/lib/apt/lists/*

FROM --platform=$QUPATH_IMAGE_PLATFORM debian:12-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e AS qupath-asset

ENV DEBIAN_FRONTEND=noninteractive

# Release/source URLs can disappear. Restore exact verified archives, or review
# a successor; never repair a download failure by merely changing the checksum.
ARG QUPATH_VERSION=0.7.1
ARG QUPATH_ASSET_SHA256=5892ad283d9b574371064b26cc7c0be63d5c4c67d36576b06f2fe3857eb30a3f
ARG QUPATH_SOURCE_SHA256=cc9e3345a6f2be3e81d44615712e829660101baccaeb089178b55f1ffed54f2a

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked set -eux; \
    rm -f /etc/apt/apt.conf.d/docker-clean; \
    echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache; \
    for i in 1 2 3 4 5; do \
      rm -rf /var/lib/apt/lists/*; \
      apt-get -o Acquire::Retries=5 -o Acquire::http::No-Cache=true update \
      && apt-get -o Acquire::Retries=5 -o Acquire::http::No-Cache=true install -y --no-install-recommends \
        ca-certificates curl xz-utils \
      && break; \
      if [ "$i" = 5 ]; then exit 1; fi; \
      sleep $((i * 5)); \
    done; \
    curl --http1.1 -fL --retry 5 --retry-delay 5 --retry-all-errors \
      -o /tmp/qupath.tar.xz \
      "https://github.com/qupath/qupath/releases/download/v${QUPATH_VERSION}/QuPath-v${QUPATH_VERSION}-Linux.tar.xz"; \
    echo "${QUPATH_ASSET_SHA256}  /tmp/qupath.tar.xz" | sha256sum -c -; \
    curl --http1.1 -fL --retry 5 --retry-delay 5 --retry-all-errors \
      -o /tmp/qupath-source.tar.gz \
      "https://github.com/qupath/qupath/archive/refs/tags/v${QUPATH_VERSION}.tar.gz"; \
    echo "${QUPATH_SOURCE_SHA256}  /tmp/qupath-source.tar.gz" | sha256sum -c -; \
    mkdir -p /opt /usr/share/qupath-source; \
    tar -xJf /tmp/qupath.tar.xz -C /opt; \
    mv /tmp/qupath-source.tar.gz "/usr/share/qupath-source/qupath-v${QUPATH_VERSION}-source.tar.gz"; \
    rm -f /tmp/qupath.tar.xz; \
    rm -rf /var/lib/apt/lists/*

FROM --platform=$QUPATH_IMAGE_PLATFORM debian:12-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e

ENV DEBIAN_FRONTEND=noninteractive

ARG QUPATH_VERSION=0.7.1
ARG QUPATH_COMMIT=e0df3f61c833a728e72a79d388251fcbb2c9a0be
ARG QUPATH_ASSET_SHA256=5892ad283d9b574371064b26cc7c0be63d5c4c67d36576b06f2fe3857eb30a3f
ARG QUPATH_SOURCE_SHA256=cc9e3345a6f2be3e81d44615712e829660101baccaeb089178b55f1ffed54f2a
ARG NOVNC_VERSION=1.7.0
ARG NOVNC_SOURCE_SHA256=b1003a11b6e6e8d8f7f5e5586daae7f8ca651d8aee0aa155ff9ac841c48f52c6
ARG WEBSOCKIFY_VERSION=0.13.0
ARG WEBSOCKIFY_SOURCE_SHA256=b6413e364efd04f3c92ec8c17747e3c4adc20157c2ef1c5d019a26d944a46df8

COPY --from=qupath-asset /opt/QuPath/ /opt/QuPath/
COPY --from=qupath-asset /usr/share/qupath-source/ /usr/share/qupath-source/
COPY --from=novnc /opt/noVNC/ /opt/noVNC/
COPY --from=novnc /opt/websockify/ /opt/websockify/

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked set -eux; \
    rm -f /etc/apt/apt.conf.d/docker-clean; \
    echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache; \
    for i in 1 2 3 4 5; do \
      rm -rf /var/lib/apt/lists/*; \
      apt-get -o Acquire::Retries=5 -o Acquire::http::No-Cache=true update \
      && apt-get -o Acquire::Retries=5 -o Acquire::http::No-Cache=true install -y --no-install-recommends \
        ca-certificates \
        curl \
        dbus-x11 \
        fonts-dejavu-core fonts-noto-cjk \
        libasound2 \
        libatk-bridge2.0-0 \
        libatk1.0-0 \
        libcairo2 \
        libfontconfig1 \
        libfreetype6 \
        libgl1 \
        libglib2.0-0 \
        libgtk-3-0 \
        libnss3 \
        libpango-1.0-0 \
        libpangocairo-1.0-0 \
        libx11-6 \
        libxcomposite1 \
        libxcursor1 \
        libxdamage1 \
        libxext6 \
        libxfixes3 \
        libxi6 \
        libxinerama1 \
        libxkbcommon0 \
        libxrandr2 \
        libxrender1 \
        libxss1 \
        libxtst6 \
        procps \
        python3 \
        openbox x11-utils \
        x11vnc \
        xauth \
        xdotool \
        xvfb \
      && break; \
      if [ "$i" = 5 ]; then exit 1; fi; \
      sleep $((i * 5)); \
    done; \
    ln -s /opt/QuPath/bin/QuPath /usr/local/bin/QuPath; \
    printf '%s\n' '#!/bin/sh' 'exec /opt/websockify/run "$@"' > /usr/local/bin/websockify; \
    chmod 0755 /opt/websockify/run /usr/local/bin/websockify; \
    mkdir -p /usr/share/qupath-taffish; \
    printf '%s\n' \
      'upstream_repo=https://github.com/qupath/qupath' \
      "upstream_tag=v${QUPATH_VERSION}" \
      "upstream_commit=${QUPATH_COMMIT}" \
      "release_asset=https://github.com/qupath/qupath/releases/download/v${QUPATH_VERSION}/QuPath-v${QUPATH_VERSION}-Linux.tar.xz" \
      "release_asset_sha256=${QUPATH_ASSET_SHA256}" \
      "source_archive=/usr/share/qupath-source/qupath-v${QUPATH_VERSION}-source.tar.gz" \
      "source_archive_sha256=${QUPATH_SOURCE_SHA256}" \
      'architecture=amd64' \
      "novnc_version=${NOVNC_VERSION}" \
      "novnc_source_sha256=${NOVNC_SOURCE_SHA256}" \
      "websockify_version=${WEBSOCKIFY_VERSION}" \
      "websockify_source_sha256=${WEBSOCKIFY_SOURCE_SHA256}" \
      > /usr/share/qupath-taffish/source.txt; \
    dpkg-query -W -f='${Package}\t${Version}\t${Installed-Size}\n' \
      > /usr/share/qupath-taffish/debian-packages.tsv; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

COPY docker/qupath-gui /usr/local/bin/qupath-gui
COPY docker/qupath-smoke.py /usr/local/bin/qupath-smoke
COPY docker/qupath-resources.py /usr/local/bin/qupath-resources
COPY docker/rfb-probe.py /opt/qupath-taffish/rfb-probe.py
COPY docker/recipes/ /opt/qupath-taffish/recipes/

ENV HOME=/root
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8
ENV LIBGL_ALWAYS_SOFTWARE=1
ENV _JAVA_AWT_WM_NONREPARENTING=1

# Build-time gate is identity/readability only, not an X11/timing test.
RUN set -eux; \
    chmod 0755 /usr/local/bin/qupath-gui /usr/local/bin/qupath-smoke /usr/local/bin/qupath-resources; \
    chmod 0755 /opt/qupath-taffish /opt/qupath-taffish/recipes; \
    chmod 0644 /opt/qupath-taffish/rfb-probe.py /opt/qupath-taffish/recipes/*; \
    qupath-smoke buildtime

EXPOSE 5801

WORKDIR /root

ENV TAFFISH_ENV=TAFFISH
ENV TAFFISH_NAME=qupath
