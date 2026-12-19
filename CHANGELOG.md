# Changelog

All notable public changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Weekly rescans of published image digests, with a transparent JSON/Markdown
  risk register and review signals for fixes, deadlines and unapproved digests.

## [0.15.1] - 2026-12-19

### Fixed

- Pass each release architecture explicitly to Trivy SBOM generation, avoiding
  AMD64 selection when scanning ARM64-only platform indexes.

## [0.15.0] - 2026-12-19

### Added

- Keyless release signatures and CycloneDX attestations for architecture
  digests, with verified index signing before promotion of image aliases.

## [0.14.2] - 2026-12-19

### Fixed

- Retry verification when registry propagation exposes only an older Cosign
  identity, retaining exact identity checks and bounded failure.

## [0.14.1] - 2026-12-19

### Fixed

- Retry temporary Cosign signature discovery failures after registry upload,
  with bounded attempts and unchanged verification requirements.

## [0.14.0] - 2026-12-19

### Fixed

- Run Cosign candidate qualification from permitted version tags instead of
  requiring `main`, preserving production environment deployment rules.

### Added

- Manual Cosign candidate qualification with GitHub OIDC, digest-bound
  CycloneDX attestations and strict workflow identity verification.

## [0.13.0] - 2026-12-18

### Added

- CycloneDX SBOM generation locally, in GitHub validation, and by published
  architecture digest in release jobs, with seven-day artifact retention.

## [0.12.0] - 2026-12-18

### Added

- Local Trivy scans and informational vulnerability reports for validated GitHub CI images.

## [0.11.7] - 2026-12-12

### Documentation

- Remove the Mercurial removal notice from the Docker Hub overview introduction
  to match the README.
- Allow explicitly documentation-only releases to retain existing inventory
  capture dates in the documentation checks.

## [0.11.6] - 2026-12-11

### Changed

- Remove the Mercurial removal notice from the README introduction.
- Track the January security and CPAN exception reviews, and planned CycloneDX
  SBOM generation, in the private TODO.

## [0.11.5] - 2026-12-11

### Security

- Document the four critical Trivy package findings on Perl 5.44.0 for both
  architectures, temporary XML/SSH risk acceptance, and the separate runtime
  qualification of kernel headers, with review due 2027-01-11.

### Fixed

- Add a temporary Perl 5.36 bootstrap exception for Test::Differences 0.73,
  whose boolean tests assume older Data::Dumper output, so Devel::NYTProf can
  still be installed with its tests enabled.
- Disable optional Internet tests during curated CPAN installation to avoid
  external server failures in Net::HTTP while retaining offline tests.

### Changed

- Remove inherited Mercurial packages from all image variants; `hg` is no longer
  available. Git remains installed.
- Upgrade inherited Debian packages in the common system stage before installing
  dependencies and compiling CPAN modules.

## [0.11.4] - 2026-11-26

### Changed

- Record the decision to defer Sigstore / Cosign image signing because the
  expected benefits do not justify the additional maintenance at this time.

## [0.11.3] - 2026-11-24

### Changed

- Update the development Perl and codex-dev targets to Perl 5.45.5.

## [0.11.2] - 2026-11-03

### Fixed

- Isolate publication digest artifacts by exact flavor and architecture so
  Codex dev digests cannot replace stable Codex digests.
- Verify the Perl runtime of each pushed digest before manifest assembly and
  check the published Codex bases before capturing inventories.
- Repair the mutable Docker Hub Codex stable alias to Perl 5.44.0 on AMD64 and
  ARM64 while preserving historical release tags.
- Refresh the versioned README and Docker Hub inventories from published images
  and document their synchronization with Git.

### Added

- Local inventory capture with optional validated Codex builds, temporary-image
  cleanup, and project guidance to capture inventories before relevant releases.

## [0.11.1] - 2026-11-03

### Fixed

- Refresh the Docker Hub module inventory, capture date, and Codex tool versions
  from the images of each publication before uploading the Overview.
- Remove the redundant JSON::SIMD announcement from the alias descriptions.

## [0.11.0] - 2026-11-03

### Changed

- Update the Perl development and codex-dev variants to Perl 5.45.4.
- Use stable Perl for `latest` and `codex`; add `dev` and `codex-dev` aliases.
- Include JSON::SIMD in the tested CPAN modules.

## [0.10.0] - 2026-10-05

### Changed

- Perl development target 5.45 now tracks Perl 5.45.3, and the Codex image
  follows that latest configured Perl target.
- GitHub Actions workflows now pin Ubuntu 26 runners explicitly instead of
  using `ubuntu-latest` or the previous Ubuntu 24.04 runner pins.
- Local Docker image validation can target one configured Perl version with
  `--perl-version`, including the matching Codex image.

## [0.9.7] - 2026-10-01

### Fixed

- Docker image publication no longer uses an `awk` variable named `default`,
  avoiding GitHub runner syntax errors while publishing Perl manifests.

## [0.9.6] - 2026-10-01

### Fixed

- Perl 5.32.1 builds now pin only Debian Bullseye security packages to a recent
  Debian snapshot, avoiding transient 404 failures from live
  `bullseye-security` mirrors without downgrading to the base image's old
  package set.
- Docker builds now configure APT retries and fetch timeouts to absorb
  transient Debian mirror timeouts.
- Codex CI validation now treats the hosted-runner Bubblewrap `/proc` mount
  denial after the RTM_NEWADDR root fallback as a known host limitation, while
  keeping unrelated sandbox failures fatal.

## [0.9.5] - 2026-10-01

### Fixed

- Docker Hub publication now verifies that the `latest` tag points to the
  current default Perl image digest, preventing stale `latest` aliases.

## [0.9.4] - 2026-08-24

### Changed

- Perl development target 5.45 now tracks Perl 5.45.2, and the Codex image
  follows that latest configured Perl target.
- DBD::Pg remains installed but is temporarily installed without its upstream
  CPAN test suite after DBD-Pg 3.21.1 failed under Perl 5.45.2 ARM64 builds.

## [0.9.3] - 2026-08-10

### Changed

- Perl stable targets 5.40 and 5.42 now track Perl 5.40.5 and 5.42.3.
- Public snapshot publication now uses a temporary checkout and archive that
  are removed automatically after each run.

## [0.9.2] - 2026-08-03

### Fixed

- Included Perl module and Codex target documentation is regenerated from the
  Perl 5.45.1 images, and public documentation tests now fail when the module
  inventory predates the current release.

## [0.9.1] - 2026-08-03

### Changed

- Perl 5.45.1 replaces Perl 5.43.9 as the development image, and the Codex
  image now builds from Perl 5.45.1.
- GitHub publication documentation now records the operator flow: publish the
  filtered public snapshot with `./publish-public.zsh`, then manually create
  the GitHub Release to trigger Docker Hub publication.
- Docker Scout CVE audit results were refreshed, and README now links to the
  public security audit and risk decisions.
- CPAN test timeout now defaults to 10800 seconds so slow ARM64 runners can
  distinguish long upstream test suites from the Bitbucket 12-hour step limit.
- Private operators can now run the full local Docker image validation matrix
  with per-job logs, a combined log, summary reports with human-readable
  durations, and cleanup of newly built images.
- Local Docker image validation now supports parallel jobs and includes a
  benchmark wrapper to compare full-matrix run times by job count.
- Codex image CI validation now labels each runtime assertion so silent failures
  identify the failing validation step and exit status.

### Fixed

- CI Buildx bootstrap no longer passes the unsupported `--timeout` flag and
  now retries transient bootstrap failures up to six times.
- The broad `cpan-outdated` update now uses the configured CPAN configure
  timeout, avoiding default 60-second configure failures on slow ARM64 runners.

## [0.8.1] - 2026-07-24

### Fixed

- Docker Hub Overview publication now installs the Perl HTTPS modules required
  by `HTTP::Tiny` on GitHub runners before contacting Docker Hub.

## [0.8.0] - 2026-07-24

### Changed

- Images now include GNU `parallel` and `hyperfine` for parallel command
  execution and command-line benchmarking.
- Docker Hub publication now updates the repository Overview from
  `DOCKERHUB.md` after release manifests are published.
- Docker Hub SOPS wrappers now use the standard local age key file by default.
- Docker Scout CVE audit results and risk acceptance guidance are documented in
  `SECURITY.md`.
- README and Docker Hub table regeneration now updates observed Codex CLI and
  RTK versions alongside the module inventory.
- README and publication documentation Docker Hub tag examples now use
  placeholder release and timestamp tags instead of nonexistent historical tags.

## [0.7.1] - 2026-07-22

### Changed

- Docker Hub publication now uses GitHub artifact actions that run on Node.js
  24, avoiding Node.js 20 deprecation warnings.

## [0.7.0] - 2026-07-22

### Changed

- Perl 5.44.0 is now the default and latest stable image in the validated and
  published matrix.
- The Codex image now follows the latest available Perl version.

### Fixed

- Bitbucket keeps AMD64 validation parallel but schedules all ARM64 validation
  steps sequentially, preventing the single matching runner's 2.5-hour queue
  timeout while retaining the maximum 720-minute runtime per step.
- License audit output is stable across current Perl::Tidy releases, and CPAN
  archive entries without readable content no longer emit uninitialized-value
  warnings.

## [0.6.0] - 2026-06-19

### Changed

- Public snapshot publication now reuses the private commit message and
  atomically recreates annotated stable or prerelease SemVer tags on the
  corresponding filtered public commit.

### Fixed

- Codex CI now retries its live sandbox smoke test as root only when an Ubuntu
  host blocks the non-root loopback address with the known RTM_NEWADDR error;
  unrelated Bubblewrap failures remain fatal.

## [0.5.2] - 2026-06-19

### Changed

- Published Perl and Codex images now run as the non-root `perl` user with
  UID/GID `1000:1000`; diagnostic targets remain root.
- Interactive Zsh sessions now skip the new-user assistant while preserving
  custom `.zshrc` files in persistent Codex state.
- The Docker Hub Overview is now versioned publicly in `DOCKERHUB.md`, with
  target and module tables kept aligned with `README.md`.
- Module version tables now record their UTC capture date when regenerated.
- Module tables now clarify that versions can vary between publication runs
  and point to each image's embedded exact inventory.
- Docker Hub documentation now explains the bundled Perl::Tidy profile,
  project overrides, profile opt-out, and ownership-safe in-place formatting.
- The Docker Hub Codex description now identifies Perl 5.43.9 explicitly as
  its development base image.
- Public documentation now describes only GitHub validation and publication;
  private Bitbucket runner and diagnostic procedures remain in private
  operations documentation.
- Codex examples use Docker's default security profile, with broad Bubblewrap
  overrides isolated in an explicitly advanced troubleshooting section.

### Fixed

- Module version reports now use the `Mojolicious` distribution version for
  the `Mojolicious::Lite` facade instead of displaying `unknown`.

## [0.5.1] - 2026-06-19

### Changed

- Docker Hub publication now runs from a published GitHub Release, using native
  stable `ubuntu-24.04` AMD64 and `ubuntu-24.04-arm` ARM64 runners.
- Architecture builds push canonical digests which GitHub later combines into
  the existing multi-architecture Perl and Codex aliases without QEMU.
- Bitbucket tag pipelines now stop after the complete validation matrix; the
  private SOPS/age credential chain remains available only as a local fallback.

### Documentation

- The release procedure now documents the protected GitHub environment,
  Docker Hub PAT setup and rotation, release approval, reruns, manifest
  verification, and the stable-runner policy.

## [0.5.0] - 2026-06-19

### Changed

- Bitbucket now runs all ARM64 validation jobs on the dedicated native
  `linux.arm64` runner and submits the complete matrix in one parallel group,
  allowing six AMD64 runners and one ARM64 runner to stay active independently.
- The manual single-image pipeline now offers AMD64, ARM64 under QEMU, and
  native ARM64 runner modes.
- GitHub workflow validation now runs `actionlint` when it is available,
  skipping that check cleanly when the tool is not installed.
- GitHub CI now uses native `ubuntu-24.04-arm` hosted runners for ARM64
  validation instead of QEMU.
- GitHub CI now validates Perl and Codex images on both `linux/amd64` and
  `linux/arm64`, matching the Bitbucket platform coverage.
- Bitbucket validation now builds every Perl and Codex image on both
  `linux/amd64` and `linux/arm64` before Docker Hub publication.
- CPAN test exceptions now include a bootstrap manifest for dependency failures
  that block a tested curated module before the main manifest can complete.

### Fixed

- Bitbucket Codex `linux/arm64` validation now runs the live Bubblewrap sandbox
  smoke test on the native ARM64 runner; only the optional QEMU debug route
  keeps the host-dependent opt-out.
- GitHub Codex `linux/arm64` validation now runs the live Bubblewrap sandbox
  smoke test on a native ARM64 runner instead of skipping it under QEMU.
- Codex validation now keeps `/usr/bin/bwrap` installed with its setuid
  fallback and avoids `no-new-privileges` so live sandbox checks keep working
  on supported native Docker hosts.
- Bitbucket ARM64 validation steps extend their step runtime to avoid
  interrupting legitimate CPAN tests before Docker Hub publication.
- Bitbucket `linux/arm64` validation for Perl 5.26.3 now preinstalls the
  failing `DateTime::Locale` dependency without upstream tests while keeping
  `DateTime` and the rest of the curated manifest tested.

## [0.4.1] - 2026-06-16

### Fixed

- Docker Hub publication now retries transient Buildx bootstrap failures,
  increases CPAN configure/test timeouts, and publishes Bitbucket images
  sequentially to avoid multi-architecture QEMU timeout failures.

## [0.4.0] - 2026-06-15

### Added

- Every image embeds a generated license inventory and available license texts
  for Debian, Perl, CPAN, and directly downloaded components; the Codex target
  adds Codex CLI and RTK to its own audit.
- Bitbucket release pipelines publish AMD64/ARM64 Perl and Codex manifests to
  Docker Hub with exact, release, rolling, and timestamped tags.
- Docker Hub credentials are maintained from 1Password in a committed
  SOPS/age-encrypted document and decrypted only inside publication jobs.
- The reusable SOPS/age scripts are vendored from `sops-age-op-framework`, so
  Docker Hub secret rotation does not require another repository checkout.

### Changed

- CI validates the embedded license audit and reports upstream components with
  missing machine-readable license metadata as `NOASSERTION`.
- The development Perl image owns `latest`; Codex uses separate `codex` tags
  and continues to resolve Codex CLI and RTK without cache.

## [0.3.0] - 2026-06-15

### Added

- The optional Codex target installs RTK and initializes its Codex integration
  automatically in the repository-local state directory.

### Changed

- Documentation records the observed Codex and RTK versions separately from
  the published Perl image matrix, while CI logs both floating versions.
- Local and CI Codex builds use the single `perl-essentials:codex` flavor,
  replacing the previous internal `codex-ci` tag.
- Perl and Codex CI builds now share `scripts/ci-build.sh`; the `codex` mode
  selects the Codex target and its dedicated validation suite.

### Fixed

- Bitbucket Codex validation now uses a dedicated 7168 MB Docker service and
  retries transient Buildx bootstrap failures before starting the build.
- Codex CI uses an ephemeral Docker volume for `/codex`, so validation works
  with both GitHub's host daemon and Bitbucket's separate Docker-in-Docker
  daemon.
- Default builds, Perl CI, and Docker publication select the Perl-only final
  image instead of accidentally building the optional Codex target.

## [0.2.5] - 2026-06-12

### Fixed

- The deterministic Perl version test now receives the public drift profile in
  GitHub while retaining private repository validation by default.
- The GitHub Perl version workflow installs the TLS modules required by
  `HTTP::Tiny`, and Docker Hub failures now include their underlying reason.

## [0.2.4] - 2026-06-12

### Fixed

- The public Perl version maintenance workflow ignores the intentionally
  private Bitbucket pipeline while private checks continue to require it.

### Documentation

- The Perl version detector, GitHub workflow, and Bitbucket custom pipeline now
  document their distinct maintenance roles and failure signals.

## [0.2.3] - 2026-06-12

### Changed

- GitHub workflows use Checkout v6 and its Node.js 24 runtime.

## [0.2.2] - 2026-06-12

### Fixed

- Codex sandbox validation also disables the outer Docker AppArmor profile that
  blocks Bubblewrap mount propagation on GitHub-hosted runners.

## [0.2.1] - 2026-06-11

### Fixed

- Codex sandbox validation grants Bubblewrap the mount capability required by
  GitHub-hosted Docker runners.

## [0.2.0] - 2026-06-11

### Added

- Optional local Codex CLI target with repository-local, ignored
  authentication and session state.

### Changed

- GitHub Actions and Bitbucket validate the optional Codex target without cache,
  including manual Zsh use and the Bubblewrap sandbox.
- The Codex documentation explains how to run Perl commands in Zsh before
  starting Codex manually.

### Fixed

- CI formatting checks run with the checkout owner's UID and GID so Git accepts
  the read-only repository mount without disabling ownership protection.
- The optional Codex target installs the distribution `bubblewrap` package and
  documents the Docker security options required by its Linux sandbox.
- Tag pipelines validate all supported Perl versions without attempting the
  deferred Docker Hub publication.
- Legacy Debian images derive GNU command aliases from the commands available
  on `PATH` and report precise runtime-tool or default-perltidy-profile
  failures.
- Runtime checks validate the system Perl::Tidy profile from a neutral
  directory, while project-local profiles retain precedence during normal use.

## [0.1.0] - 2026-06-11

### Added

- Multi-version Perl container images with curated tested and no-test CPAN
  manifests.
- CI validation across legacy, stable, and development Perl versions.
- Module inventory, manifest validation, smoke-test, integration-test, and
  Perl-version maintenance tooling.
- Shell configuration for interactive container use.
- MIT licensing and third-party notices.

[Unreleased]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.7...HEAD
[0.11.7]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.6...v0.11.7
[0.11.6]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.5...v0.11.6
[0.11.5]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.4...v0.11.5
[0.11.4]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.3...v0.11.4
[0.11.3]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.2...v0.11.3
[0.11.2]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.1...v0.11.2
[0.11.1]: https://github.com/M-M-M-M/perl-essentials/compare/v0.11.0...v0.11.1
[0.11.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.10.0...v0.11.0
[0.10.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.9.7...v0.10.0
[0.9.7]: https://github.com/M-M-M-M/perl-essentials/compare/v0.9.6...v0.9.7
[0.9.6]: https://github.com/M-M-M-M/perl-essentials/compare/v0.9.5...v0.9.6
[0.9.5]: https://github.com/M-M-M-M/perl-essentials/compare/v0.9.4...v0.9.5
[0.9.4]: https://github.com/M-M-M-M/perl-essentials/compare/v0.9.3...v0.9.4
[0.9.3]: https://github.com/M-M-M-M/perl-essentials/compare/v0.9.2...v0.9.3
[0.9.2]: https://github.com/M-M-M-M/perl-essentials/compare/v0.9.1...v0.9.2
[0.9.1]: https://github.com/M-M-M-M/perl-essentials/compare/v0.8.1...v0.9.1
[0.8.1]: https://github.com/M-M-M-M/perl-essentials/compare/v0.8.0...v0.8.1
[0.8.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.7.1...v0.8.0
[0.7.1]: https://github.com/M-M-M-M/perl-essentials/compare/v0.7.0...v0.7.1
[0.7.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.5.2...v0.6.0
[0.5.2]: https://github.com/M-M-M-M/perl-essentials/compare/v0.5.1...v0.5.2
[0.5.1]: https://github.com/M-M-M-M/perl-essentials/compare/v0.5.0...v0.5.1
[0.5.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.4.1...v0.5.0
[0.4.1]: https://github.com/M-M-M-M/perl-essentials/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.2.5...v0.3.0
[0.2.5]: https://github.com/M-M-M-M/perl-essentials/compare/v0.2.4...v0.2.5
[0.2.4]: https://github.com/M-M-M-M/perl-essentials/compare/v0.2.3...v0.2.4
[0.2.3]: https://github.com/M-M-M-M/perl-essentials/compare/v0.2.2...v0.2.3
[0.2.2]: https://github.com/M-M-M-M/perl-essentials/compare/v0.2.1...v0.2.2
[0.2.1]: https://github.com/M-M-M-M/perl-essentials/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/M-M-M-M/perl-essentials/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/M-M-M-M/perl-essentials/releases/tag/v0.1.0
