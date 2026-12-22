#!/usr/bin/env bash
set -o errexit
set -o nounset
set -o pipefail

helm repo add cilium https://helm.cilium.io/
helm repo update

# Cilium default
# helm template cilium cilium/cilium --version 1.20.0 \
#     --namespace kube-system \
#     > cilium.yaml

if command -v gsed >/dev/null 2>&1; then
    SED="gsed"
else
    SED="sed"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_FILE="${SCRIPT_DIR}/cilium.yaml"
TEMP_FILE="$(mktemp)"
trap 'rm -f "${TEMP_FILE}"' EXIT

# Cilium as a gateway-api provider
helm template cilium cilium/cilium --version 1.20.3 \
    --namespace kube-system \
    --set hubble.enabled=true \
    --set hubble.tls.enabled=true \
    --set hubble.tls.auto.method=certmanager \
    --set hubble.tls.auto.certManagerIssuerRef.group="cert-manager.io" \
    --set hubble.tls.auto.certManagerIssuerRef.kind="Issuer" \
    --set hubble.tls.auto.certManagerIssuerRef.name="hubble-issuer" \
    --set kubeProxyReplacement=true \
    --set gatewayAPI.enabled=true \
    --set l2announcements.enabled=true \
    --api-versions='gateway.networking.k8s.io/v1/GatewayClass' \
    --set "k8sServiceHost=<KUBE_VIP_CONTROL_PLANE_VIP>" \
    --set k8sServicePort=6443 \
    | sed '/helm.sh\/chart:/d' \
    > "${TEMP_FILE}"

# replace default pod 10.X.X.X CIDR with 172.16.0.0/12
"${SED}" -i 's|10\.0\.0\.0/8|172.16.0.0/12|g' "${TEMP_FILE}"

if grep -q '10\.0\.0\.0/8' "${TEMP_FILE}"; then
    echo "error: unrewritten default CIDR 10.0.0.0/8 remains in ${TEMP_FILE}" >&2
    exit 1
fi

if ! grep -q '172\.16\.0\.0/12' "${TEMP_FILE}"; then
    echo "error: expected pod CIDR 172.16.0.0/12 not found in ${TEMP_FILE}" >&2
    exit 1
fi

# add yamllint disable-file directive to the top of the file
"${SED}" -i '1s|^|# yamllint disable-file\n|' "${TEMP_FILE}"

mv "${TEMP_FILE}" "${OUTPUT_FILE}"
trap - EXIT
