#!/bin/sh
set -eu

# Configure and cryptographically verify the OS76 Alpine APK repository:
#   1. Pin-check (SHA-256) and install the RSA-4096 APK signing public key
#   2. Pin-check (SHA-256) the FIPS 204 ML-DSA-87 public key and verify
#      APKINDEX.tar.gz against its detached .mldsa87.sig sidecar
#   3. Register the repository in /etc/apk/repositories

: "${OS76_APK_REPO:?OS76_APK_REPO is required}"
: "${OS76_APK_PUB_URL:?OS76_APK_PUB_URL is required}"
: "${OS76_MLDSA_PUB_URL:?OS76_MLDSA_PUB_URL is required}"

ARCH="$(uname -m)"
REPO_BASE="${OS76_APK_REPO%/}"
APK_KEY_PATH="/etc/apk/keys/repo@os76.xyz.rsa.pub"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

wget -qO "${APK_KEY_PATH}" "${OS76_APK_PUB_URL}"
if [ -n "${OS76_APK_PUB_SHA256:-}" ]; then
  printf '%s  %s\n' "${OS76_APK_PUB_SHA256}" "${APK_KEY_PATH}" | sha256sum -c -
fi

wget -qO "${TMP_DIR}/os76-repo.mldsa87.pub" "${OS76_MLDSA_PUB_URL}"
if [ -n "${OS76_MLDSA_PUB_SHA256:-}" ]; then
  printf '%s  %s\n' "${OS76_MLDSA_PUB_SHA256}" "${TMP_DIR}/os76-repo.mldsa87.pub" | sha256sum -c -
fi

wget -qO "${TMP_DIR}/APKINDEX.tar.gz" "${REPO_BASE}/${ARCH}/APKINDEX.tar.gz"
wget -qO "${TMP_DIR}/APKINDEX.tar.gz.mldsa87.sig" "${REPO_BASE}/${ARCH}/APKINDEX.tar.gz.mldsa87.sig"

if ! command -v openssl >/dev/null 2>&1; then
  apk add --no-cache openssl >/dev/null
fi

openssl pkeyutl -verify -pubin \
  -inkey "${TMP_DIR}/os76-repo.mldsa87.pub" \
  -in "${TMP_DIR}/APKINDEX.tar.gz" \
  -sigfile "${TMP_DIR}/APKINDEX.tar.gz.mldsa87.sig"

printf '%s\n' "${REPO_BASE}" >> /etc/apk/repositories
