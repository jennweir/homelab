#!/usr/bin/env bash
set -o errexit
set -o nounset
set -o pipefail
shopt -s failglob

oc adm wait-for-stable-cluster --minimum-stable-period=5s

CURRENT_ISSUER=$(oc get authentication cluster -o jsonpath='{.spec.serviceAccountIssuer}')
GCP_BUCKET=$(echo "${CURRENT_ISSUER}" | cut -d "/" -f4)
TEMPDIR=$(mktemp -d)

# reference: https://docs.okd.io/latest/post_installation_configuration/changing-cloud-credentials-configuration.html#rotating-bound-service-keys_key-rotation-gcp
oc get --raw /openid/v1/jwks > "${TEMPDIR}/jwks.new.json"

gcloud storage cp "${TEMPDIR}/jwks.new.json" "gs://${GCP_BUCKET}/keys.json"

cat > "${TEMPDIR}/openid-configuration" <<EOF
{
  "issuer": "${CURRENT_ISSUER}",
  "jwks_uri": "${CURRENT_ISSUER}/keys.json",
  "response_types_supported": ["id_token"],
  "subject_types_supported": ["public"],
  "id_token_signing_alg_values_supported": ["RS256"],
  "claims_supported": ["aud", "exp", "sub", "iat", "iss"]
}
EOF

gcloud storage cp "${TEMPDIR}/openid-configuration" "gs://${GCP_BUCKET}/.well-known/openid-configuration"
