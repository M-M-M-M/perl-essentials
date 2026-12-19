#!/bin/sh
set -eu
if [ "$#" -ne 3 ]; then
    printf 'Usage: %s TAG PLATFORM OUTPUT_DIRECTORY\n' "$0" >&2
    exit 2
fi
tag=$1
platform=$2
output=$3
mkdir -p "$output"
docker buildx imagetools inspect --raw "perlessentials/perl-essentials:$tag" > "$output/index.json"
digest=$(perl -MJSON::PP -0777 -e '
    my $arch = shift; $arch =~ s{^linux/}{};
    my $index = decode_json(<>);
    my @matches = grep { ($_->{platform}{os} || "") eq "linux" && ($_->{platform}{architecture} || "") eq $arch } @{$index->{manifests} || []};
    die "Expected one platform image\n" unless @matches == 1;
    my $digest = $matches[0]{digest};
    die "Invalid platform image digest\n" unless $digest =~ /\Asha256:[0-9a-f]{64}\z/;
    print $digest;
' "$platform" "$output/index.json")
printf '%s\n' "perlessentials/perl-essentials@$digest" > "$output/image.txt"
trivy image --image-src remote --platform "$platform" --scanners vuln --ignorefile '' \
    --format json --output "$output/raw.json" --exit-code 0 "perlessentials/perl-essentials@$digest"
trivy --version > "$output/scanner.txt"
perl scripts/security-risk.pl --report "$output/raw.json" --digest "$digest" \
    --platform "$platform" > "$output/review.json"
