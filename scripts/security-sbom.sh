#!/bin/sh
set -eu
if [ "$#" -lt 2 ] || [ "$#" -gt 4 ]; then
    printf 'Usage: %s IMAGE OUTPUT_DIRECTORY [docker|remote] [linux/amd64|linux/arm64]\n' "$0" >&2
    exit 2
fi
image=$1
output=$2
source=${3:-docker}
platform=${4:-}
case "$platform" in ""|linux/amd64|linux/arm64) ;; *) exit 2 ;; esac
case "$source" in
    docker) image=$(docker image inspect --format '{{.Id}}' "$image") ;;
    remote)
        printf '%s\n' "$image" | grep -Eq '^.+@sha256:[0-9a-f]{64}$' || {
            printf 'Remote SBOM requires an immutable image digest\n' >&2
            exit 2
        }
        ;;
    *) exit 2 ;;
esac
mkdir -p "$output"
printf '%s\n' "$image" > "$output/sbom-image.txt"
trivy --version > "$output/sbom-scanner.txt"
set -- trivy image --image-src "$source" --format cyclonedx
if [ -n "$platform" ]; then
    set -- "$@" --platform "$platform"
    printf '%s\n' "$platform" > "$output/sbom-platform.txt"
fi
"$@" --output "$output/sbom.json" "$image"
perl -MJSON::PP -0777 -e '
    my $bom = decode_json(<>);
    die "Invalid or empty CycloneDX SBOM\n"
        unless $bom->{bomFormat} eq "CycloneDX" && $bom->{specVersion}
        && ref($bom->{metadata}{component}) eq "HASH"
        && ref($bom->{components}) eq "ARRAY" && @{$bom->{components}};
' "$output/sbom.json"
