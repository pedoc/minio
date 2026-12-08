#!/usr/bin/env bash
# Build the MinIO server binaries used by the container image.
#
# Usage: build-image.sh <RELEASE.tag> <source-dir> <output-dir>
#
# The source directory must be a git checkout of the requested tag: the
# upstream version stamping script reads the commit id from git.
set -euo pipefail

version="${1:?usage: build-image.sh <RELEASE.tag> <source-dir> <output-dir>}"
src_dir="${2:?source directory is required}"
out_dir="${3:-${src_dir}/dist}"

case "$version" in
    RELEASE.*) ;;
    *)
        echo "version must be a MinIO release tag such as RELEASE.2025-04-22T22-12-26Z" >&2
        exit 2
        ;;
esac

version_date="${version#RELEASE.}"

mkdir -p "$out_dir"
out_dir="$(cd "$out_dir" && pwd)"

# MINIO_RELEASE=RELEASE makes the binary report a release tag instead of
# DEVELOPMENT.*. The explicit date argument keeps the tag stable even when the
# checkout is shallow, because the fallback is the commit time.
ldflags="$(cd "$src_dir" && MINIO_RELEASE=RELEASE go run buildscripts/gen-ldflags.go "$version_date")"
echo "ldflags: $ldflags"

for arch in amd64 arm64; do
    echo "building linux/${arch}"
    (
        cd "$src_dir"
        CGO_ENABLED=0 GOOS=linux GOARCH="$arch" \
            go build -tags "kqueue timetzdata" -trimpath \
            -ldflags "$ldflags" -o "${out_dir}/minio-${arch}" .
    )
done

# Refuse to publish a binary that lost its release stamp. Use Python instead
# of grep/ripgrep: the latter is not installed on every GitHub runner image.
for arch in amd64 arm64; do
    if ! python3 - "${out_dir}/minio-${arch}" "RELEASE.${version_date}" <<'PY'
import sys

path, needle = sys.argv[1], sys.argv[2].encode()
with open(path, "rb") as stream:
    while chunk := stream.read(1 << 20):
        if needle in chunk:
            raise SystemExit(0)
raise SystemExit(1)
PY
    then
        echo "release tag missing from ${out_dir}/minio-${arch}" >&2
        exit 1
    fi
done

sha256sum "${out_dir}"/minio-* > "${out_dir}/SHA256SUMS"
cat "${out_dir}/SHA256SUMS"
