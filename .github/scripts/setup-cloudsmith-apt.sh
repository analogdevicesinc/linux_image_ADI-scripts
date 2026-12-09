#!/bin/bash
# Copyright (c) 2026 Analog Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0

set -eo pipefail

# Configure the private Cloudsmith apt repository manually (must run as root).
# The generated setup.deb.sh does not forward basic-auth credentials to its own
# requests (GPG key / config), so it fails on private repos - do it by hand.
# Env: CLOUDSMITH_ORG, CLOUDSMITH_REPO, CLOUDSMITH_USERNAME, CLOUDSMITH_API_KEY
# Optional: CLOUDSMITH_GPG_KEY_ID (repo signing key id), CLOUDSMITH_DISTRO, CLOUDSMITH_CODENAME
# Distro/codename default to the os-release of this system, matching how packages are
# published (see install-app.sh DISTRIBUTION_NAME, e.g. ubuntu/noble, debian/trixie).

: "${CLOUDSMITH_ORG:?}" "${CLOUDSMITH_REPO:?}" "${CLOUDSMITH_USERNAME:?}" "${CLOUDSMITH_API_KEY:?}"
KEY_ID="${CLOUDSMITH_GPG_KEY_ID:-8738CAA79D75968F}"
OS_ID="$(. /etc/os-release && echo "${ID}")"
OS_CODENAME="$(. /etc/os-release && echo "${VERSION_CODENAME}")"
DISTRO="${CLOUDSMITH_DISTRO:-${OS_ID}}"
CODENAME="${CLOUDSMITH_CODENAME:-${OS_CODENAME}}"

BASE="https://dl.cloudsmith.io/basic/${CLOUDSMITH_ORG}/${CLOUDSMITH_REPO}"
NAME="${CLOUDSMITH_ORG}-${CLOUDSMITH_REPO}"
KEYRING="/usr/share/keyrings/${NAME}-archive-keyring.gpg"
LIST="/etc/apt/sources.list.d/${NAME}.list"
AUTH="/etc/apt/auth.conf.d/${NAME}.conf"

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y apt-transport-https ca-certificates curl gnupg

CURL=(curl -k -u "${CLOUDSMITH_USERNAME}:${CLOUDSMITH_API_KEY}" -1sSL --fail-with-body)

rm -f "${KEYRING}"
"${CURL[@]}" "${BASE}/gpg.${KEY_ID}.key" | gpg --dearmor > "${KEYRING}"
"${CURL[@]}" "${BASE}/config.deb.txt?distro=${DISTRO}&codename=${CODENAME}&component=main" > "${LIST}"

# apt authentication for the private repo
mkdir -p /etc/apt/auth.conf.d
printf 'machine dl.cloudsmith.io login %s password %s\n' "${CLOUDSMITH_USERNAME}" "${CLOUDSMITH_API_KEY}" > "${AUTH}"
chmod 600 "${AUTH}"
chmod 644 "${KEYRING}" "${LIST}"

# Make sure the key path used by the list matches the one we installed
grep -q "signed-by" "${LIST}" && sed -i "s#signed-by=[^] ]*#signed-by=${KEYRING}#" "${LIST}"

apt-get update
