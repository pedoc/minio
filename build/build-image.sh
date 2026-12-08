#!/usr/bin/env bash
# Build the MinIO server and mc binaries used by the container image.
#
# Usage: build-image.sh <minio-version> <mc-version> <minio-src> <mc-src> <output-dir>
#
# The source directories must be git checkouts of the requested tags: the
# upstream version stamping scripts read the commit id from git.
set -euo pipefail

version="${1:?usage: build-image.sh <minio-version> <mc-version> <minio-src> <mc-src> <output-dir>}"
mc_version="${2:?mc version is required}"
src_dir="${3:?minio source directory is required}"
mc_src_dir="${4:?mc source directory is required}"
out_dir="${5:-${src_dir}/dist}"

case "$version" in
    RELEASE.*) ;;
    *)
        echo "version must be a MinIO release tag such as RELEASE.2025-04-22T22-12-26Z" >&2
        exit 2
        ;;
esac

case "$mc_version" in
    RELEASE.*) ;;
    *)
        echo "mc version must be an mc release tag such as RELEASE.2025-04-16T18-13-26Z" >&2
        exit 2
        ;;
esac

version_date="${version#RELEASE.}"
mc_version_date="${mc_version#RELEASE.}"

mkdir -p "$out_dir"
out_dir="$(cd "$out_dir" && pwd)"

# MINIO_RELEASE=RELEASE and MC_RELEASE=RELEASE make the binaries report a
# release tag instead of DEVELOPMENT.*. The explicit date keeps the tag stable
# even when the checkout is shallow, because the fallback is the commit time.
minio_ldflags="$(cd "$src_dir" && MINIO_RELEASE=RELEASE go run buildscripts/gen-ldflags.go "$version_date")"
mc_ldflags="$(cd "$mc_src_dir" && MC_RELEASE=RELEASE go run buildscripts/gen-ldflags.go "$mc_version_date")"
echo "minio ldflags: $minio_ldflags"
echo "mc ldflags: $mc_ldflags"

for arch in amd64 arm64; do
    echo "building linux/${arch}"
    (
        cd "$src_dir"
        CGO_ENABLED=0 GOOS=linux GOARCH="$arch" \
            go build -tags "kqueue timetzdata" -trimpath \
            -ldflags "$minio_ldflags" -o "${out_dir}/minio-${arch}" .
    )
    (
        cd "$mc_src_dir"
        CGO_ENABLED=0 GOOS=linux GOARCH="$arch" \
            go build -tags "kqueue" -trimpath \
            -ldflags "$mc_ldflags" -o "${out_dir}/mc-${arch}" .
    )
done

# Refuse to publish a binary that lost its release stamp. Use Python instead
# of grep/ripgrep: the latter is not installed on every GitHub runner image.
has_stamp() {
    python3 - "$1" "$2" <<'PY'
import sys

path, needle = sys.argv[1], sys.argv[2].encode()
with open(path, "rb") as stream:
    while chunk := stream.read(1 << 20):
        if needle in chunk:
            raise SystemExit(0)
raise SystemExit(1)
PY
}

for arch in amd64 arm64; do
    has_stamp "${out_dir}/minio-${arch}" "RELEASE.${version_date}" || {
        echo "release tag missing from ${out_dir}/minio-${arch}" >&2
        exit 1
    }
    has_stamp "${out_dir}/mc-${arch}" "RELEASE.${mc_version_date}" || {
        echo "release tag missing from ${out_dir}/mc-${arch}" >&2
        exit 1
    }
done

cp "${mc_src_dir}/LICENSE" "${out_dir}/mc-LICENSE"

sha256sum \
    "${out_dir}/minio-amd64" "${out_dir}/minio-arm64" \
    "${out_dir}/mc-amd64" "${out_dir}/mc-arm64" > "${out_dir}/SHA256SUMS"
cat "${out_dir}/SHA256SUMS"
