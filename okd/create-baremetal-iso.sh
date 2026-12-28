#!/usr/bin/env bash
set -o errexit
set -o nounset
set -o pipefail
shopt -s failglob

OKD_RELEASE="5.0.0-okd-scos.10"
INSTALL_CONFIG_TEMPLATE="./okd/install-config.yaml"
AGENT_CONFIG_TEMPLATE="./okd/agent-config.yaml"
PULL_SECRET_FILE="./okd/pull-secret.txt"
SSH_KEY="${HOME}/.ssh/okd-cluster-key"
RELEASE_URL="https://github.com/okd-project/okd/releases/download/${OKD_RELEASE}"

os_name="$(uname -s)"
case "${os_name}" in
    Darwin) os="mac" ;;
    Linux) os="linux" ;;
    *) printf 'Unsupported OS: %s\n' "${os_name}" >&2; exit 1 ;;
esac
arch_name="$(uname -m)"
case "${arch_name}" in
    arm64|aarch64) arch="arm64" ;;
    x86_64|amd64) arch="" ;;
    *) printf 'Unsupported architecture: %s\n' "${arch_name}" >&2; exit 1 ;;
esac
ASSET_IDENTIFIER="${os}${arch:+-${arch}}"

CLIENT_ARCHIVE="openshift-client-${ASSET_IDENTIFIER}-${OKD_RELEASE}.tar.gz"
INSTALL_ARCHIVE="openshift-install-${ASSET_IDENTIFIER}-${OKD_RELEASE}.tar.gz"

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/okd-inception.XXXXXXXX")"
CONFIG_DIR="${WORK_DIR}/config"

curl -fL -o "${WORK_DIR}/${CLIENT_ARCHIVE}" "${RELEASE_URL}/${CLIENT_ARCHIVE}"
curl -fL -o "${WORK_DIR}/${INSTALL_ARCHIVE}" "${RELEASE_URL}/${INSTALL_ARCHIVE}"
curl -fL -o "${WORK_DIR}/sha256sum.txt" "${RELEASE_URL}/sha256sum.txt"

# sha256sum validation
awk -v client="${CLIENT_ARCHIVE}" -v installer="${INSTALL_ARCHIVE}" '
    $2 == client || $2 == installer { print; n++ }
    END { if (n != 2) exit 1 }
' "${WORK_DIR}/sha256sum.txt" > "${WORK_DIR}/sha256sum.verify"
(cd "${WORK_DIR}" && shasum -a 256 -c sha256sum.verify)

tar -xzf "${WORK_DIR}/${CLIENT_ARCHIVE}" -C "${WORK_DIR}"
tar -xzf "${WORK_DIR}/${INSTALL_ARCHIVE}" -C "${WORK_DIR}"

printf "Continue? [y/N] "
read -r response
case "${response}" in
    [yY]|[yY][eE][sS]) ;;
    *) exit 1 ;;
esac

if [[ ! -f "${INSTALL_CONFIG_TEMPLATE}" || ! -f "${AGENT_CONFIG_TEMPLATE}" ]]; then
    printf 'Error: Missing %s or %s. Exiting.\n' "${INSTALL_CONFIG_TEMPLATE}" "${AGENT_CONFIG_TEMPLATE}" >&2
    exit 1
fi

echo "Copying ${INSTALL_CONFIG_TEMPLATE} and ${AGENT_CONFIG_TEMPLATE} to ${CONFIG_DIR}/..."
mkdir -p "${CONFIG_DIR}"
cp "${INSTALL_CONFIG_TEMPLATE}" "${AGENT_CONFIG_TEMPLATE}" "${CONFIG_DIR}/"

if [[ -f "${PULL_SECRET_FILE}" ]]; then
    echo "Replacing pull secret in ${CONFIG_DIR}/install-config.yaml with contents from ${PULL_SECRET_FILE}..."
    PULL_SECRET="$(jq -c . "${PULL_SECRET_FILE}")"
    export PULL_SECRET
    yq -i '.pullSecret = strenv(PULL_SECRET)' "${CONFIG_DIR}/install-config.yaml"
    unset PULL_SECRET
    echo "Pull secret replaced successfully."
else
    printf 'Error: Pull secret file %s is missing. Exiting.\n' "${PULL_SECRET_FILE}" >&2
    exit 1
fi

if [[ ! -f "${SSH_KEY}" ]]; then
    ssh-keygen -t ecdsa -N '' -f "${SSH_KEY}"
fi
if [[ -f "${SSH_KEY}.pub" ]]; then
    echo "Adding public SSH key to ${CONFIG_DIR}/install-config.yaml..."
    PUBLIC_KEY="$(<"${SSH_KEY}.pub")"
    export PUBLIC_KEY
    yq -i '.sshKey = strenv(PUBLIC_KEY)' "${CONFIG_DIR}/install-config.yaml"
    unset PUBLIC_KEY
    echo "Public SSH key added successfully."
else
    printf 'Error: SSH public key %s is missing. Exiting.\n' "${SSH_KEY}.pub" >&2
    exit 1
fi

"${WORK_DIR}/openshift-install" --dir="${CONFIG_DIR}" agent create image

AGENT_ISO=("${CONFIG_DIR}/agent."*.iso)
printf '\nInstaller ISO: %s\n' "${AGENT_ISO[0]}"
