#!/usr/bin/env bash
set -o errexit
set -o nounset
set -o pipefail
shopt -s failglob

OKD_RELEASE="5.0.0-okd-scos.10"
ASSET_IDENTIFIER="mac-arm64"
CONFIG_TEMPLATE_DIR="./okd/config-templates"
INSTALL_CONFIG_TEMPLATE="./okd/config-templates/install-config.yaml"
PULL_SECRET_FILE="./okd/pull-secret.txt"
SSH_KEY="${HOME}/.ssh/okd-cluster-key"

podman pull quay.io/okd/scos-release:"${OKD_RELEASE}"
oc adm release extract --tools quay.io/okd/scos-release:"${OKD_RELEASE}"

tar -xvzf openshift-client-"${ASSET_IDENTIFIER}"-"${OKD_RELEASE}".tar.gz
tar -xvzf openshift-install-"${ASSET_IDENTIFIER}"-"${OKD_RELEASE}".tar.gz
sha256sum -c sha256sum.txt

printf "Continue? [y/N] "
read -r response
case "$response" in
    [yY]|[yY][eE][sS]) ;;
    *) exit 1 ;;
esac

cp -r "${CONFIG_TEMPLATE_DIR}" "${CONFIG_TEMPLATE_DIR}-backup"

if [[ -f "${INSTALL_CONFIG_TEMPLATE}" && -f "${PULL_SECRET_FILE}" ]]; then
    echo "Creating ${INSTALL_CONFIG_TEMPLATE} from template..."
    echo "Replacing pull secret in ${INSTALL_CONFIG_TEMPLATE} with contents from ${PULL_SECRET_FILE}..."
    pull_secret=$(cat "${PULL_SECRET_FILE}" | tr -d '\n' | jq -c .)
    escaped_pull_secret=$(echo "$pull_secret" | sed 's/"/\\"/g')
    yq -i ".pullSecret = \"$escaped_pull_secret\"" "${INSTALL_CONFIG_TEMPLATE}"
    echo "Pull secret replaced successfully."
else
    echo -e "Error: Either ${INSTALL_CONFIG_TEMPLATE} or ${PULL_SECRET_FILE} is missing. Exiting."
    exit 1
fi

ssh-keygen -t ecdsa -N '' -f "${SSH_KEY}"
# Add the public key to the install-config.yaml
if [[ -f "${INSTALL_CONFIG_TEMPLATE}" && -f "${SSH_KEY}.pub" ]]; then
    echo "Adding public SSH key to ${INSTALL_CONFIG_TEMPLATE}..."
    public_key=$(cat "${SSH_KEY}.pub" | tr -d '\n')
    escaped_public_key=$(echo "$public_key" | sed 's/"/\\"/g')
    yq -i ".sshKey = \"$escaped_public_key\"" "${INSTALL_CONFIG_TEMPLATE}"
    echo "Public SSH key added successfully."
else
    echo -e "Error: Either ${INSTALL_CONFIG_TEMPLATE} or the SSH public key is missing. Exiting."
    exit 1
fi

cp -r "${CONFIG_TEMPLATE_DIR}" "${CONFIG_TEMPLATE_DIR}-copy-with-secrets"

./openshift-install --dir="${CONFIG_TEMPLATE_DIR}" agent create image
