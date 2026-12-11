FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    live-build \
    debootstrap \
    squashfs-tools \
    xorriso \
    isolinux \
    syslinux-common \
    dosfstools \
    mtools \
    grub-pc-bin \
    grub-efi-amd64-bin \
    grub-efi-ia32-bin \
    shim-signed \
    curl \
    gnupg \
    ca-certificates \
    cpio \
    rsync \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
ENTRYPOINT ["/bin/bash", "-c"]
