#!/bin/sh

set -eu

: "${DOCKERHUB_USERNAME:?DOCKERHUB_USERNAME must be set}"
: "${PERL_VERSION:?PERL_VERSION must be set}"
: "${CPAN_CONFIGURE_TIMEOUT:=1200}"
: "${CPAN_TEST_TIMEOUT:=10800}"

command="${1:-}"
mode="${2:-}"
repository="${DOCKERHUB_USERNAME}/perl-essentials"

usage()
{
    printf 'Usage: %s build [perl|codex] PLATFORM DIGEST_FILE\n' "$0" >&2
    printf '       %s manifest [perl|codex] DIGEST_FILE...\n' "$0" >&2
    printf '       %s verify-latest [perl|codex]\n' "$0" >&2
    exit 2
}

select_target()
{
    case "${mode}" in
    perl)
        target="final"
        ;;
    codex)
        target="codex"
        ;;
    *)
        usage
        ;;
    esac
}

build_digest()
{
    platform="${3:-}"
    digest_file="${4:-}"
    test -n "${platform}" && test -n "${digest_file}" || usage

    select_target
    metadata_file="${digest_file}.metadata.json"
    mkdir -p "$(dirname "${digest_file}")"

    set -- docker buildx build \
        --progress plain \
        --platform "${platform}" \
        --target "${target}" \
        --build-arg PERL_VERSION="${PERL_VERSION}" \
        --build-arg CPAN_CONFIGURE_TIMEOUT="${CPAN_CONFIGURE_TIMEOUT}" \
        --build-arg CPAN_TEST_TIMEOUT="${CPAN_TEST_TIMEOUT}" \
        --tag "${repository}" \
        --output "type=image,name=${repository},push-by-digest=true,name-canonical=true,push=true" \
        --metadata-file "${metadata_file}"
    if [ "${mode}" = "codex" ]; then
        set -- "$@" --no-cache
    fi
    set -- "$@" .
    "$@"

    perl -MJSON::PP -0777 -e '
        my $metadata = decode_json(<STDIN>);
        my $digest = $metadata->{"containerimage.digest"};
        die "Build metadata does not contain containerimage.digest\n"
            if !defined $digest || $digest !~ /\Asha256:[0-9a-f]{64}\z/;
        print "$digest\n";
    ' < "${metadata_file}" > "${digest_file}"
    digest=$(cat "${digest_file}")
    actual_perl=$(docker run --rm --platform "${platform}" --entrypoint perl \
        "${repository}@${digest}" -MConfig -e 'print $Config{version}')
    if [ "${actual_perl}" != "${PERL_VERSION}" ]; then
        rm -f "${digest_file}" "${metadata_file}"
        printf 'Published digest has unexpected Perl: expected %s, got %s\n' \
            "${PERL_VERSION}" "${actual_perl}" >&2
        exit 1
    fi
    rm -f "${metadata_file}"
}

publish_manifest()
{
    shift 2
    test "$#" -eq 2 || usage

    : "${PUBLISH_TIMESTAMP:?PUBLISH_TIMESTAMP must be set}"
    : "${RELEASE_TAG:?RELEASE_TAG must be set}"

    select_target
    first_digest_file=$1
    second_digest_file=$2
    first_digest=$(tr -d '\r\n' < "${first_digest_file}")
    second_digest=$(tr -d '\r\n' < "${second_digest_file}")
    for digest in "${first_digest}" "${second_digest}"; do
        if ! printf '%s\n' "${digest}" \
            | grep -Eq '^sha256:[0-9a-f]{64}$'
        then
            printf 'Invalid architecture digest\n' >&2
            exit 1
        fi
    done

    if [ "${mode}" = "perl" ]; then
        series=$(printf '%s\n' "${PERL_VERSION}" | awk -F. \
            '{ print $1 "." $2 }')
        primary_tag="${repository}:${PERL_VERSION}"
        set -- \
            --tag "${repository}:${PERL_VERSION}-${PUBLISH_TIMESTAMP}" \
            --tag "${primary_tag}" \
            --tag "${repository}:${series}" \
            --tag "${repository}:${RELEASE_TAG}-${PERL_VERSION}"
	if awk -F'|' -v version="${PERL_VERSION}" \
		'$2 == "stable" { default_version = $1 } END { exit !(default_version == version) }' \
		perl-versions.conf
	then
		set -- "$@" --tag "${repository}:latest"
	fi
        if awk -F'|' -v version="${PERL_VERSION}" '$1 == version && $2 == "development" { found=1 } END { exit !found }' perl-versions.conf; then
            set -- "$@" --tag "${repository}:dev"
        fi
    else
        flavor=codex
        if awk -F'|' -v version="${PERL_VERSION}" '$1 == version && $2 == "development" { found=1 } END { exit !found }' perl-versions.conf; then
            flavor=codex-dev
        fi
        primary_tag="${repository}:${flavor}"
        set -- \
            --tag "${repository}:${flavor}-${PUBLISH_TIMESTAMP}" \
            --tag "${primary_tag}" \
            --tag "${repository}:${RELEASE_TAG}-${flavor}"
    fi

    if [ -n "${PUBLISH_COSIGN_IDENTITY:-}" ]; then
        candidate="${repository}:cosign-${RELEASE_TAG}-${mode}-${PERL_VERSION}-${PUBLISH_TIMESTAMP}"
        docker buildx imagetools create --tag "$candidate" \
            "${repository}@${first_digest}" "${repository}@${second_digest}"
        signed_digest=$(image_digest "$candidate")
        printf '%s\n' "$signed_digest" | grep -Eq '^sha256:[0-9a-f]{64}$' || exit 1
        scripts/security-sign.sh "${repository}@$signed_digest" \
            "local/manifest-security/${mode}-${PERL_VERSION}" \
            "$PUBLISH_COSIGN_IDENTITY" --image-only
        docker buildx imagetools create "$@" "${repository}@$signed_digest"
        promoted_digest=$(image_digest "$primary_tag")
        test "$promoted_digest" = "$signed_digest" || {
            printf 'Promoted manifest differs from signed digest\n' >&2
            exit 1
        }
    else
        docker buildx imagetools create "$@" \
            "${repository}@${first_digest}" \
            "${repository}@${second_digest}"
    fi
    docker buildx imagetools inspect "${primary_tag}"
}

default_perl_version()
{
	awk -F'|' '$2 == "stable" { default_version = $1 } END { print default_version }' \
		perl-versions.conf
}

image_digest()
{
    docker buildx imagetools inspect "$1" \
        | awk '/^Digest:/ { print $2; exit }'
}

verify_latest()
{
    shift 2
    test "$#" -eq 0 || usage

    select_target
    if [ "${mode}" != "perl" ]; then
        printf 'Skipping latest verification for %s target\n' "${mode}"
        return 0
    fi

    default_version=$(default_perl_version)
    if [ "${PERL_VERSION}" != "${default_version}" ]; then
        printf 'Skipping latest verification for non-default Perl %s\n' \
            "${PERL_VERSION}"
        return 0
    fi

    version_tag="${repository}:${PERL_VERSION}"
    latest_tag="${repository}:latest"
    version_digest=$(image_digest "${version_tag}")
    latest_digest=$(image_digest "${latest_tag}")

    if [ -z "${version_digest}" ] || [ -z "${latest_digest}" ]; then
        printf 'Cannot read Docker Hub digests for %s and %s\n' \
            "${version_tag}" "${latest_tag}" >&2
        exit 1
    fi

    if [ "${version_digest}" != "${latest_digest}" ]; then
        printf 'Docker Hub latest digest mismatch: %s=%s %s=%s\n' \
            "${latest_tag}" "${latest_digest}" \
            "${version_tag}" "${version_digest}" >&2
        exit 1
    fi

    printf 'Docker Hub latest digest matches %s: %s\n' \
        "${version_tag}" "${latest_digest}"
}

case "${command}" in
build)
    build_digest "$@"
    ;;
manifest)
    publish_manifest "$@"
    ;;
verify-latest)
    verify_latest "$@"
    ;;
*)
    usage
    ;;
esac
