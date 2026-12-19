#!/bin/sh
set -eu
if [ "$#" -ne 3 ]; then
    printf 'Usage: %s IMAGE@DIGEST SBOM_DIRECTORY CERTIFICATE_IDENTITY\n' "$0" >&2
    exit 2
fi
image=$1
output=$2
identity=$3
printf '%s\n' "$image" | grep -Eq '^.+@sha256:[0-9a-f]{64}$' || exit 2
: "${ACTIONS_ID_TOKEN_REQUEST_URL:?GitHub OIDC environment required}"
: "${ACTIONS_ID_TOKEN_REQUEST_TOKEN:?GitHub OIDC environment required}"
test "$(cat "$output/sbom-image.txt")" = "$image" || {
    printf 'SBOM image reference does not match signing subject\n' >&2
    exit 1
}
perl -MJSON::PP -0777 -e '
    my $bom = decode_json(<>);
    die "Invalid SBOM\n" unless $bom->{bomFormat} eq "CycloneDX"
        && ref($bom->{components}) eq "ARRAY" && @{$bom->{components}};
' "$output/sbom.json"
cosign version > "$output/cosign-version.txt"
cosign sign --yes "$image"
cosign verify --certificate-identity "$identity" \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    "$image" > "$output/signature-verification.json"
cosign attest --yes --type cyclonedx --predicate "$output/sbom.json" "$image"
cosign verify-attestation --type cyclonedx --certificate-identity "$identity" \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    "$image" > "$output/attestation-verification.json"
