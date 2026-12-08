# syntax=docker/dockerfile:1

# Minimal runtime for the statically linked MinIO server.
#
# build/build-image.sh builds the binary on the build platform and the
# workflow builds one image per architecture, so the runtime stage only
# copies files and does not need QEMU emulation.
FROM gcr.io/distroless/static-debian12:latest

ARG TARGETARCH
ARG MINIO_VERSION

COPY --chmod=0755 dist/minio-${TARGETARCH} /usr/bin/minio
COPY LICENSE /licenses/minio/LICENSE

# Keep the environment defaults from the upstream image so deployments that
# use the *_FILE variables continue to work. HOME is writable and points at
# the data volume because the distroless root filesystem is read-only for
# application state.
ENV MINIO_ACCESS_KEY_FILE=access_key \
    MINIO_SECRET_KEY_FILE=secret_key \
    MINIO_ROOT_USER_FILE=access_key \
    MINIO_ROOT_PASSWORD_FILE=secret_key \
    MINIO_KMS_SECRET_KEY_FILE=kms_master_key \
    MINIO_CONFIG_ENV_FILE=config.env \
    MC_CONFIG_DIR=/tmp/.mc \
    HOME=/data

ENTRYPOINT ["/usr/bin/minio"]
CMD ["server", "/data"]

VOLUME ["/data"]

LABEL org.opencontainers.image.title="MinIO" \
      org.opencontainers.image.description="MinIO object storage server" \
      org.opencontainers.image.version="${MINIO_VERSION}" \
      org.opencontainers.image.licenses="AGPL-3.0-or-later"
