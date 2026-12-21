#!/bin/bash
# Copyright (c) 2026 Analog Devices, Inc.
#
# SPDX-License-Identifier: Apache-2.0

set -eo pipefail

# Env: WORKSPACE, PACKAGE_NAME, CONTAINER, CLOUDSMITH_ORG, CLOUDSMITH_REPO, CLOUDSMITH_VERSION
ARTIFACTS=$(find "${WORKSPACE}/artifacts" -type f -not -name "*-dbgsym_*")

while IFS="" read -r file; do
    filename=$(basename "${file}")
    stable=$(echo "${filename}" | sed 's/\.g[0-9a-f]\+//')
    ext="${stable##*.}"
    if [[ "${ext}" == "deb" || "${ext}" == "dsc" ]]; then
        cloudsmith push deb --republish --no-wait-for-sync \
            "${CLOUDSMITH_ORG}/${CLOUDSMITH_REPO}/${DISTRIBUTION_NAME}" "$file"
    fi
done <<< "$ARTIFACTS"
