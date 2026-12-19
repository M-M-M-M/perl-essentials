#!/bin/sh
set -eu
if [ "$#" -lt 3 ] || [ "$#" -gt 4 ]; then
    printf 'Usage: %s IMAGE@DIGEST OUTPUT_DIRECTORY CERTIFICATE_IDENTITY [--image-only]\n' "$0" >&2
    exit 2
fi
image=$1
output=$2
identity=$3
mode=${4:-sbom}
case "$mode" in sbom|--image-only) ;; *) exit 2 ;; esac
printf '%s\n' "$image" | grep -Eq '^.+@sha256:[0-9a-f]{64}$' || exit 2
: "${ACTIONS_ID_TOKEN_REQUEST_URL:?GitHub OIDC environment required}"
: "${ACTIONS_ID_TOKEN_REQUEST_TOKEN:?GitHub OIDC environment required}"
mkdir -p "$output"
printf '%s\n' "$image" > "$output/signed-image.txt"
if [ "$mode" = sbom ]; then
    test "$(cat "$output/sbom-image.txt")" = "$image" || {
        printf 'SBOM image reference does not match signing subject\n' >&2
        exit 1
    }
    perl -MJSON::PP -0777 -e '
        my $bom = decode_json(<>);
        die "Invalid SBOM\n" unless $bom->{bomFormat} eq "CycloneDX"
            && ref($bom->{components}) eq "ARRAY" && @{$bom->{components}};
    ' "$output/sbom.json"
fi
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
        if [ "$attempt" -ge 6 ]; then
            return "$status"
        fi
        printf 'Verification not yet successful, retrying (%s/6)\n' "$attempt" >&2
        attempt=$((attempt + 1))
        sleep 5
    done
}
cosign version > "$output/cosign-version.txt"
cosign sign --yes "$image"
verify_visible "$output/signature-verification.json" cosign verify --certificate-identity "$identity" \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    "$image"
if [ "$mode" = sbom ]; then
    cosign attest --yes --type cyclonedx --predicate "$output/sbom.json" "$image"
    verify_visible "$output/attestation-verification.json" cosign verify-attestation --type cyclonedx --certificate-identity "$identity" \
        --certificate-oidc-issuer https://token.actions.githubusercontent.com \
        "$image"
fi
