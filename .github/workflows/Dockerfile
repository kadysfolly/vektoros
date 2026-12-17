# Dockerfile — Compile VektorOS 26.1 Gaming ISO depuis Windows / macOS / Linux
# Utilisation :
#   docker build -t vektoros-builder .
#   docker run --rm --privileged -v "%cd%\out:/out" vektoros-builder
FROM archlinux:latest

RUN pacman-key --init && \
    pacman-key --populate archlinux && \
    pacman -Syu --needed --noconfirm archiso git squashfs-tools dosfstools e2fsprogs openssl && \
    pacman -Scc --noconfirm

WORKDIR /build
COPY build-vektoros-iso.sh vektor-optimize.sh ./
RUN chmod +x build-vektoros-iso.sh vektor-optimize.sh

ENV OUT_DIR=/out
ENV WORK_DIR=/tmp/vektor-work

CMD ["/build/build-vektoros-iso.sh"]
