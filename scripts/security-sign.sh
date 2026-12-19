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
verify_visible()
{
    result=$1
    shift
    attempt=1
    while :; do
        if "$@" > "$result.pending"; then
            mv "$result.pending" "$result"
            return 0
        else
            status=$?
        fi
        if [ "$status" -ne 10 ] || [ "$attempt" -ge 6 ]; then
            return "$status"
        fi
        printf 'Signature not yet visible, retrying discovery (%s/6)\n' "$attempt" >&2
        attempt=$((attempt + 1))
        sleep 5
    done
}
cosign version > "$output/cosign-version.txt"
cosign sign --yes "$image"
verify_visible "$output/signature-verification.json" cosign verify --certificate-identity "$identity" \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    "$image"
cosign attest --yes --type cyclonedx --predicate "$output/sbom.json" "$image"
verify_visible "$output/attestation-verification.json" cosign verify-attestation --type cyclonedx --certificate-identity "$identity" \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    "$image"
