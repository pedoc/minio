# MinIO multi-architecture image build

This directory builds a self-hosted, multi-architecture MinIO image from an
upstream release tag. It is not an official MinIO build.

## Why this exists

MinIO removed the embedded Console from the community edition in
`RELEASE.2025-05-24T17-08-30Z` and stopped publishing community releases after
`RELEASE.2025-10-15T17-29-55Z`. The upstream Dockerfile also starts from
`minio/minio:latest`, which is no longer available.

`RELEASE.2025-04-22T22-12-26Z` is the last community release with the full
embedded Console. This build pins that tag and cross-compiles both
architectures from source.

## Build

Requirements: Go 1.24.2 or newer, git, and Python 3.

```bash
git clone --depth 1 --branch RELEASE.2025-04-22T22-12-26Z \
  https://github.com/minio/minio.git src
git clone --depth 1 --branch RELEASE.2025-04-16T18-13-26Z \
  https://github.com/minio/mc.git mc-src
bash build/build-image.sh RELEASE.2025-04-22T22-12-26Z \
  RELEASE.2025-04-16T18-13-26Z src mc-src src/dist
```

The script writes `src/dist/minio-amd64`, `minio-arm64`, `mc-amd64`,
`mc-arm64`, the mc license and `SHA256SUMS`. It refuses to continue if a
release tag is missing from the binaries.

## Image

```bash
cp build/Dockerfile src/Dockerfile.art
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -f src/Dockerfile.art \
  --build-arg MINIO_VERSION=RELEASE.2025-04-22T22-12-26Z \
  --build-arg MC_VERSION=RELEASE.2025-04-16T18-13-26Z \
  -t ghcr.io/pedoc/minio:RELEASE.2025-04-22T22-12-26Z \
  --push src
```

The runtime stage is `registry.access.redhat.com/ubi9/ubi-minimal`, matching
the RHEL family used by the official image. It provides `/bin/sh`, coreutils
and `curl`; `/usr/bin/mc` is bundled as in the official image. The entrypoint
is the upstream `dockerscripts/docker-entrypoint.sh`, so both
`docker run image server /data` and `docker run image minio server /data`
work. In Kubernetes use `args:` (not `command:`) for `server /data ...`,
because `command` replaces the entrypoint script.

The only operational difference from the official image is that
`/sbin/nologin` is absent from `ubi-minimal`; the entrypoint references it
only when `MINIO_USERNAME`/`MINIO_GROUPNAME` are set, which this deployment
does not use.

## GitHub Actions

The workflow `.github/workflows/build-image.yml` builds and pushes to GHCR.
Run it from **Actions → Build MinIO image → Run workflow** and enter the
MinIO and mc release tags.

GHCR packages are private by default. To allow anonymous pulls, open the
package settings and change its visibility to public.

To also push to the CNB registry, add the repository secrets
`CNB_USERNAME` (normally `cnb`) and `CNB_TOKEN`, then enable `push_cnb` when
dispatching the workflow. The CNB image path is
`docker.cnb.cool/pedoc/public/minio:<tag>`.

## License

MinIO and mc are licensed under AGPL-3.0-or-later. The image contains the
upstream `LICENSE` files under `/licenses/minio/LICENSE` and
`/licenses/mc/LICENSE`. The corresponding source is the upstream tags named
in the image version labels; this repository contains the build recipe and
any local modifications.
