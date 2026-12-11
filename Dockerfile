ARG PERL_VERSION=5.44.0
FROM perl:${PERL_VERSION}-threaded AS system

ARG PERL_VERSION
ARG TARGETARCH
ARG HYPERFINE_VERSION=1.20.0
ARG HYPERFINE_AMD64_SHA256=63ad53934062118f5b0be11785e0bb1603d4b91667d1921f2fd8df9a8712040a
ARG HYPERFINE_ARM64_SHA256=90875cb1db7a1d797c311174d061728361e58fc70e3b62262a00635ac3b1997c

LABEL org.opencontainers.image.title="perl-essentials" \
      org.opencontainers.image.description="Threaded Perl with a curated, up-to-date set of CPAN modules" \
      org.opencontainers.image.version="${PERL_VERSION}" \
      org.opencontainers.image.licenses="MIT"

# These packages support interactive troubleshooting.
RUN printf '%s\n' \
      'Acquire::Retries "5";' \
      'Acquire::http::Timeout "120";' \
      'Acquire::https::Timeout "120";' \
      > /etc/apt/apt.conf.d/80-retries \
 && if grep -q '^VERSION_CODENAME=bullseye$' /etc/os-release; then \
      sed -i \
        -e 's|^# deb http://snapshot.debian.org/archive/debian-security/|deb http://snapshot.debian.org/archive/debian-security/|g' \
        -e 's|snapshot.debian.org/archive/debian-security/[0-9TZ]*|snapshot.debian.org/archive/debian-security/20260901T000000Z|g' \
        -e 's|^deb http://deb.debian.org/debian-security bullseye-security|# deb http://deb.debian.org/debian-security bullseye-security|g' \
        /etc/apt/sources.list; \
      printf 'Acquire::Check-Valid-Until "false";\n' \
        > /etc/apt/apt.conf.d/99archive; \
    elif grep -q '^VERSION_CODENAME=buster$' /etc/os-release; then \
      sed -i \
        -e 's|deb.debian.org/debian|archive.debian.org/debian|g' \
        -e 's|security.debian.org/debian-security|archive.debian.org/debian-security|g' \
        -e '/buster-updates/d' \
        /etc/apt/sources.list; \
      printf 'Acquire::Check-Valid-Until "false";\n' \
        > /etc/apt/apt.conf.d/99archive; \
    fi \
 && apt-get update \
 && apt-get purge -y mercurial mercurial-common \
 && apt-get upgrade -y \
 && apt-get install -y --no-install-recommends \
      ca-certificates \
      coreutils \
      curl \
      findutils \
      git \
      grep \
      parallel \
      ripgrep \
      sed \
      spell \
      vim \
      zsh \
 && hyperfine_arch="${TARGETARCH:-$(dpkg --print-architecture)}" \
 && case "${hyperfine_arch}" in \
      amd64) \
        hyperfine_target=x86_64-unknown-linux-gnu; \
        hyperfine_sha="${HYPERFINE_AMD64_SHA256}"; \
        ;; \
      arm64) \
        hyperfine_target=aarch64-unknown-linux-gnu; \
        hyperfine_sha="${HYPERFINE_ARM64_SHA256}"; \
        ;; \
      *) \
        printf 'Unsupported hyperfine architecture: %s\n' "${hyperfine_arch}" >&2; \
        exit 1; \
        ;; \
    esac \
 && hyperfine_archive="hyperfine-v${HYPERFINE_VERSION}-${hyperfine_target}.tar.gz" \
 && hyperfine_dir="/tmp/hyperfine-v${HYPERFINE_VERSION}-${hyperfine_target}" \
 && curl -fsSL \
      "https://github.com/sharkdp/hyperfine/releases/download/v${HYPERFINE_VERSION}/${hyperfine_archive}" \
      -o "/tmp/${hyperfine_archive}" \
 && printf '%s  %s\n' "${hyperfine_sha}" "/tmp/${hyperfine_archive}" \
      | sha256sum -c - \
 && tar -xzf "/tmp/${hyperfine_archive}" -C /tmp \
 && install -m 0755 "${hyperfine_dir}/hyperfine" /usr/local/bin/hyperfine \
 && install -d /usr/local/share/man/man1 \
 && install -m 0644 "${hyperfine_dir}/hyperfine.1" \
      /usr/local/share/man/man1/hyperfine.1 \
 && cat "${hyperfine_dir}/LICENSE-APACHE" "${hyperfine_dir}/LICENSE-MIT" \
      > /tmp/LICENSE-HYPERFINE \
 && rm -rf "/tmp/${hyperfine_archive}" "${hyperfine_dir}" \
 && git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git /opt/oh-my-zsh \
 && ln -s "$(command -v cat)" /usr/local/bin/gcat \
 && ln -s "$(command -v find)" /usr/local/bin/gfind \
 && ln -s "$(command -v grep)" /usr/local/bin/ggrep \
 && ln -s "$(command -v sed)" /usr/local/bin/gsed \
 && rm -rf /var/lib/apt/lists/*

ENV ZSH=/opt/oh-my-zsh

COPY config/perl-essentials.zsh /etc/zsh/zshrc

WORKDIR /opt/perl-essentials

COPY cpanfile cpanfile-bootstrap-notest cpanfile-notest perl-versions.conf ./
COPY AGENTS.md .perltidyrc THIRD-PARTY-NOTICES.md ./
COPY LICENSES/ ./LICENSES/
COPY .perltidyrc /etc/perltidyrc
COPY scripts/ ./scripts/

# Interactive target for debugging the base image and CPAN installations
# manually. No broad CPAN update or curated module installation has run yet.
FROM system AS debug-base
CMD ["zsh", "-l"]

FROM debug-base AS modules

ARG CPAN_CONFIGURE_TIMEOUT=1200
ARG CPAN_TEST_TIMEOUT=10800

# This image deliberately favors current CPAN modules over reproducible
# dependency versions. Tests are skipped only for this broad upgrade because
# unrelated upstream test failures must not prevent the curated test pass.
RUN cpanm --save-dists /tmp/cpan-dists \
      --configure-timeout "${CPAN_CONFIGURE_TIMEOUT}" \
      -in App::cpanoutdated \
 && cpan-outdated -p | cpanm --save-dists /tmp/cpan-dists \
      --configure-timeout "${CPAN_CONFIGURE_TIMEOUT}" \
      -in

# Curated distributions that need installation run their CPAN test suites.
# Current core/dual-life modules are not downgraded merely to rerun tests.
# Bootstrap exceptions are installed first when a dependency's upstream tests
# would otherwise block a tested curated module. Documented direct exceptions
# are installed after the tested manifest. Every module in all groups still has
# to pass the smoke test.
RUN if scripts/list-cpanfile-modules.pl cpanfile-bootstrap-notest | grep -q .; then \
      cpanm --save-dists /tmp/cpan-dists \
        --configure-timeout "${CPAN_CONFIGURE_TIMEOUT}" \
        -in --installdeps --cpanfile cpanfile-bootstrap-notest .; \
    fi \
 && NO_NETWORK_TESTING=1 cpanm --save-dists /tmp/cpan-dists \
      --configure-timeout "${CPAN_CONFIGURE_TIMEOUT}" \
      --test-timeout "${CPAN_TEST_TIMEOUT}" \
      --installdeps --cpanfile cpanfile . \
 && if scripts/list-cpanfile-modules.pl cpanfile-notest | grep -q .; then \
      cpanm --save-dists /tmp/cpan-dists \
        --configure-timeout "${CPAN_CONFIGURE_TIMEOUT}" \
        -in --installdeps --cpanfile cpanfile-notest .; \
    fi \
 && scripts/check-manifests.pl cpanfile cpanfile-bootstrap-notest cpanfile-notest \
 && scripts/smoke-test.pl cpanfile cpanfile-bootstrap-notest cpanfile-notest \
 && scripts/check-runtime-tools.sh \
 && scripts/module-versions.pl cpanfile cpanfile-bootstrap-notest cpanfile-notest > /opt/perl-essentials/module-versions.txt \
 && perl -MJSON::PP -e 'print JSON::PP->new->canonical->encode([{ \
      name => "ohmyzsh", version => $ARGV[0], license => "MIT", \
      source => "https://github.com/ohmyzsh/ohmyzsh", \
      license_file => "/opt/oh-my-zsh/LICENSE.txt" \
    }, { \
      name => "hyperfine", version => $ARGV[1], license => "Apache-2.0 OR MIT", \
      source => "https://github.com/sharkdp/hyperfine", \
      license_file => "/tmp/LICENSE-HYPERFINE" \
    }])' "$(git -C /opt/oh-my-zsh rev-parse HEAD)" \
      "${HYPERFINE_VERSION}" \
      > /tmp/direct-components.json \
 && /opt/perl-essentials/scripts/license-audit.pl \
      --output /opt/perl-essentials/licenses \
      --dpkg-status /var/lib/dpkg/status \
      --debian-copyright-root /usr/share/doc \
      --cpan-dists /tmp/cpan-dists \
      --direct-components /tmp/direct-components.json \
      --perl-version "$(perl -MConfig -e 'print $Config{version}')" \
      --perl-license "$(perl -MConfig -e 'print "$Config{privlib}/pod/perlartistic.pod"')" \
      --perl-license "$(perl -MConfig -e 'print "$Config{privlib}/pod/perlgpl.pod"')" \
 && rm -rf /root/.cpanm /tmp/cpan-dists /tmp/direct-components.json \
      /tmp/LICENSE-HYPERFINE

FROM modules AS debug
CMD ["zsh", "-l"]

FROM modules AS final

RUN groupadd --gid 1000 perl \
 && useradd --uid 1000 --gid 1000 --create-home \
      --home-dir /home/perl --shell /bin/zsh perl \
 && touch /home/perl/.zshrc \
 && chmod 0755 /home/perl \
 && chown perl:perl /home/perl/.zshrc \
 && mkdir -p /work \
 && chown perl:perl /work

ENV HOME=/home/perl

WORKDIR /work
USER perl:perl
CMD ["perl", "-v"]

FROM final AS codex

USER root

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bubblewrap \
      curl \
      gawk \
 && chown root:root /usr/bin/bwrap \
 && chmod 4755 /usr/bin/bwrap \
 && test "$(stat -c '%a:%U:%G' /usr/bin/bwrap)" = "4755:root:root" \
 && mkdir -p /opt/codex \
 && curl -fsSL https://chatgpt.com/codex/install.sh \
      | CODEX_HOME=/opt/codex \
        CODEX_INSTALL_DIR=/usr/local/bin \
        CODEX_NON_INTERACTIVE=1 \
        sh \
 && curl -fsSL \
      https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh \
      | RTK_INSTALL_DIR=/usr/local/bin sh \
 && curl -fsSL \
      https://raw.githubusercontent.com/openai/codex/main/LICENSE \
      -o /tmp/LICENSE-CODEX \
 && curl -fsSL \
      https://raw.githubusercontent.com/rtk-ai/rtk/master/LICENSE \
      -o /tmp/LICENSE-RTK \
 && perl -MJSON::PP -e 'print JSON::PP->new->canonical->encode([ \
      { name => "codex-cli", version => $ARGV[0], license => "Apache-2.0", \
        source => "https://github.com/openai/codex", \
        license_file => "/tmp/LICENSE-CODEX" }, \
      { name => "rtk", version => $ARGV[1], license => "Apache-2.0", \
        source => "https://github.com/rtk-ai/rtk", \
        license_file => "/tmp/LICENSE-RTK" } \
    ])' \
      "$(codex --version | awk '{ print $2 }')" \
      "$(rtk --version | awk '{ print $2 }')" \
      > /tmp/codex-components.json \
 && /opt/perl-essentials/scripts/license-audit.pl \
      --output /tmp/licenses-codex \
      --base-inventory /opt/perl-essentials/licenses/inventory.json \
      --direct-components /tmp/codex-components.json \
 && rm -rf /opt/perl-essentials/licenses \
 && mv /tmp/licenses-codex /opt/perl-essentials/licenses \
 && rm -f /tmp/LICENSE-CODEX /tmp/LICENSE-RTK /tmp/codex-components.json \
 && rm -rf /var/lib/apt/lists/*

ENV CODEX_HOME=/codex \
    HOME=/codex \
    RTK_TELEMETRY_DISABLED=1

RUN mkdir -p "${CODEX_HOME}" \
 && chown perl:perl "${CODEX_HOME}"

WORKDIR /work
USER perl:perl
ENTRYPOINT ["/opt/perl-essentials/scripts/codex-entrypoint.sh"]
CMD ["codex"]

# Keep unqualified builds equivalent to the Perl-only final image.
FROM final AS default
