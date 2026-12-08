# syntax=docker/dockerfile:1

# Runtime aligned with the official MinIO image: RHEL UBI 9 minimal provides
# /bin/sh, coreutils and curl, so `docker exec`, compose health checks and the
# upstream docker-entrypoint.sh keep working. mc is bundled as in the official
# image.
#
# The base is pinned by digest so the runtime does not drift between builds.
# Performance note: the binaries are cross-compiled by build/build-image.sh on
# the build platform, so this stage only copies files and never runs the
# target architecture under QEMU.
FROM registry.access.redhat.com/ubi9/ubi-minimal:9.9@sha256:8f9823218c47955ba8bb32eb9840a3c0ee5c95a026f301cc96d041afa9fec411

ARG TARGETARCH
ARG MINIO_VERSION
ARG MC_VERSION

COPY --chmod=0755 dist/minio-${TARGETARCH} /usr/bin/minio
COPY --chmod=0755 dist/mc-${TARGETARCH} /usr/bin/mc
COPY --chmod=0755 dockerscripts/docker-entrypoint.sh /usr/bin/docker-entrypoint.sh
COPY LICENSE /licenses/minio/LICENSE
COPY dist/mc-LICENSE /licenses/mc/LICENSE

# Keep the environment defaults from the upstream image so deployments that
# use the *_FILE variables continue to work.
ENV MINIO_ACCESS_KEY_FILE=access_key \
    MINIO_SECRET_KEY_FILE=secret_key \
    MINIO_ROOT_USER_FILE=access_key \
    MINIO_ROOT_PASSWORD_FILE=secret_key \
    MINIO_KMS_SECRET_KEY_FILE=kms_master_key \
    MINIO_UPDATE_MINISIGN_PUBKEY=RWTx5Zr1tiHQLwG9keckT0c45M3AGeHD6IvimQHpyRywVWGbP1aVSGav \
    MINIO_CONFIG_ENV_FILE=config.env \
    MC_CONFIG_DIR=/tmp/.mc

ENTRYPOINT ["/usr/bin/docker-entrypoint.sh"]
CMD ["minio"]

VOLUME ["/data"]

LABEL org.opencontainers.image.title="MinIO" \
      org.opencontainers.image.description="MinIO object storage server" \
      org.opencontainers.image.version="${MINIO_VERSION}" \
      io.minio.mc.version="${MC_VERSION}" \
      org.opencontainers.image.licenses="AGPL-3.0-or-later"
