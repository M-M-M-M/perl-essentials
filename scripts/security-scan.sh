#!/bin/sh
set -eu
if [ "$#" -ne 2 ]; then
    printf 'Usage: %s IMAGE OUTPUT_DIRECTORY\n' "$0" >&2
    exit 2
fi
image=$1
output=$2
mkdir -p "$output"
trivy --version > "$output/scanner.txt"
docker image inspect "$image" > "$output/image.json"
trivy image --image-src docker --scanners vuln --ignorefile '' \
    --exit-code 0 --format json --output "$output/raw.json" "$image"
perl -MJSON::PP -0777 -e '
    my $report = decode_json(<>);
    die "Invalid Trivy report\n" unless $report->{SchemaVersion} == 2
        && ref($report->{Results}) eq "ARRAY" && @{$report->{Results}};
' "$output/raw.json"
