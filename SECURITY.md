# Security

## Maintainer decision of 2026-12-17

The maintainer accepts the residual risk of findings without an available
corrective package in the six locally audited Perl 5.44 and Codex stable/development
images on AMD64 and ARM64. This includes the two gawk critical findings in Codex.
These remain affected findings, with no scanner suppression. Review by
2027-01-11, or earlier when a correction becomes available. This decision does
not accept findings with available corrections or extend to unscanned images.

## Local matrix validation of 2026-12-18

All 20 final images passed build validation. Codex development AMD64 passed
on retry after a transient Mojolicious 9.55 test failure; a targeted reinstall
also passed. A network cause was not established. The Codex AMD64 sandbox test
was skipped under ARM64 emulation by the existing environment-specific check.

Trivy 0.77.0 scanned all 20 exact image IDs. No finding had a corrective version
reported. Coverage was Debian packages only, not CPAN or the complete Codex/RTK
supply chain. The maintainer's acceptance of findings without available fixes
applies to this audited matrix, with review by 2027-01-11 or earlier on a fix.
These are accepted risks, not findings proven non-applicable. Old archived or
snapshot Debian repositories can limit corrective package availability.

Local evidence: `local/security-rebuild-20261217/summary.txt`, `jobs.tsv`,
`scan-summary.json`, and `scans/` (raw reports, image IDs and database versions).

## Local and CI vulnerability checks

Run `scripts/security-scan.sh IMAGE local/security-reports` with Docker and
Trivy installed. The command scans a local final image, preserves raw JSON,
image metadata and scanner/database versions, and rejects scanner errors or
empty reports. Vulnerability findings are informational during rollout.
GitHub CI scans its validated images without additional builds and retains
evidence for seven days. Use standard runners in the public repository.

Trivy coverage must be checked in each report; current local scans detected
Debian packages only. Dependency-Check remains experimental: alternate manifests
require temporary copies named `cpanfile`, conditional requirements are parsed
incorrectly, and Cpanel::JSON::XS is incorrectly matched to the cPanel product.
Manifest version zero is not an installed version.

## Trivy critical findings: decision of 2026-12-11

This decision covers only the validated local Perl 5.44.0 final images on
Debian 13.8, for `linux/arm64` and `linux/amd64`. It does not automatically
cover other Perl versions, Codex variants, downstream applications, or host
kernels. Four package findings represent three CVEs, identical on both platforms.

Trivy 0.77.0 scanned OS packages on 2026-12-11 using the vulnerability database
updated at 2026-12-10 13:11:34 UTC. All four raw findings remain CRITICAL and
`affected`, with no `FixedVersion`. Qualification below does not change those
raw results or suppress them. CPAN was not covered by these scans.

<!-- markdownlint-disable MD013 -->

| Package          | Installed Debian version               | CVE             | Local qualification                                     |
| ---------------- | -------------------------------------- | --------------- | ------------------------------------------------------- |
| `libxml2`        | `2.12.7+dfsg+really2.9.14-2.1+deb13u3` | CVE-2026-6653   | Accepted risk, temporary                                |
| `libxml2-dev`    | `2.12.7+dfsg+really2.9.14-2.1+deb13u3` | CVE-2026-6653   | Accepted risk, temporary; same source vulnerability     |
| `linux-libc-dev` | `6.12.121-1`                           | CVE-2026-143060 | Not affected at image runtime; host assessment separate |
| `openssh-client` | `1:10.0p1-7+deb13u4`                   | CVE-2026-60002  | Accepted risk, temporary                                |

<!-- markdownlint-enable MD013 -->

### XML parsing: CVE-2026-6653

A use-after-free in `xmlParseInternalSubset`, involving entity handling in
crafted XML, can cause denial of service. Trivy uses NVD severity CRITICAL
(CVSS 3.1: 9.8). Debian marks the installed Trixie version vulnerable but
classifies this as a minor issue with `no-dsa`. Fixes exist upstream and in
Debian unstable; none is identified for the installed Trixie package.
See the [Debian assessment](https://security-tracker.debian.org/tracker/CVE-2026-6653).

Keep both packages: XML parsing is required by the curated stack, including
XML::LibXML and XPath support; development files support native module builds.
Runtime inspection confirms XML::LibXML 2.0213 loads libxml2 2.9.14 (20914).
The Debian version containing `really2.9.14` must not be interpreted as a fixed
2.12 library. `libxml2-dev` also contains `libxml2.a`, so it is not merely
headers: downstream static linking can carry the same vulnerable code.

Accept the residual risk temporarily for the development image. Reachability
from downstream XML input has not been exhaustively audited. Consumers parsing
untrusted XML should disable external entity and network resolution where
compatible, bound input and execution resources, and isolate the parser.
These are consumer requirements to assess, not safeguards enforced globally by
this image; they are not proof that every trigger is blocked.

### Kernel headers: CVE-2026-143060

The vulnerability is in the running Linux kernel's `ksmbd` SMB server: incorrect
DACL evaluation can grant unauthorized file reads or writes. Trivy reports
CRITICAL with a Red Hat CVSS 3.1 score of 9.1. Debian tracks the Linux source
package as vulnerable for Trixie and fixed in unstable.
See the [Debian assessment](https://security-tracker.debian.org/tracker/CVE-2026-143060).

Keep `linux-libc-dev` for native compilation. Package-file inspection on both
architectures found headers and no kernel image or executable kernel modules.
Installing these headers does not install or activate `ksmbd`. Qualify this
specific image-runtime finding as not affected because the vulnerable kernel
implementation is absent from that package. This is not a blanket CVE false
positive: containers share the host/VM kernel, whose version, patches and
`ksmbd` exposure must be assessed separately by the operator. Rebuilding the
image does not patch that kernel. Compilation of a separate kernel or privileged
kernel-management workflows require a new assessment.

### SSH client: CVE-2026-60002

A use-after-free can occur on the SSH client when a server changes its host key
during key re-exchange. Trivy uses NVD severity CRITICAL (CVSS 3.1: 9.4).
Debian marks the installed Trixie package vulnerable, classifies it as a minor
issue with `no-dsa`, and records a fix in unstable starting at OpenSSH 10.4p1.
See the [Debian assessment](https://security-tracker.debian.org/tracker/CVE-2026-60002).

Keep the client for Git over SSH, interactive SSH and Net::SFTP::Foreign.
This is a client-side issue: not running an SSH server in the container does
not eliminate it. Accept the residual risk temporarily for connections to
controlled destinations. Consumers should verify host keys, restrict SSH/SFTP
endpoints and avoid forwarding agents or exposing unnecessary credentials.
Host-key verification alone is not demonstrated to block this rekeying flaw.
Connections to untrusted or compromised servers require separate risk approval.
These operational restrictions are not enforced by the image.

### Ownership, expiry and evidence

Decision owner: repository maintainer. Accepted on 2026-12-11 following the
maintainer's decision to preserve the required XML, build and SSH capabilities.
Review all four entries by **2027-01-11**, or earlier when Debian publishes a
corrective package, new exploitability evidence appears, or usage/exposure
changes. Expiry requires a new documented decision; there is no automatic renewal.

Prefer Debian-maintained corrections and rebuild, retest and rescan before
closing an entry. Keep raw alerts visible; no `.trivyignore`, scanner suppression,
or VEX asserting non-applicability for XML or SSH is added. No automatic
monitoring job is configured by this decision. The other HIGH and lower-severity
findings are outside this acceptance.

Local evidence (retained outside the public snapshot):

- `local/security-apt/final-544-{arm64,amd64}.json`: complete raw reports.
- `local/security-apt/final-544-summary.json`: exact image IDs and counts.
- `local/security-apt/final-trivy-version.txt`: scanner/database versions.
- `local/security-apt/package-files-{arm64,amd64}.txt`: package-file checks.
- `local/validate-images/apt-no-mercurial/`: build/validation reports.

## Docker Scout audit

Last local audit: 2026-07-24.

Docker Scout CLI: `v1.22.0 (go1.26.3 - darwin/arm64)`. Docker Scout reported
that `v1.23.1` was available during the scan.

The audit covered the canonical Docker Hub tags that were published at the
time, for both supported platforms:

- Tags: `5.26.3`, `5.32.1`, `5.36.3`, `5.38.5`, `5.40.4`, `5.42.2`,
  `5.43.9`, `5.44.0`, and `codex`
- Platforms: `linux/amd64` and `linux/arm64`
- Repository: `perlessentials/perl-essentials`

Aliases such as `5.44`, `latest`, timestamp tags, and release tags were not
scanned separately because they point to the same published manifests.
The Perl 5.45 development target was added after this audit and must be
included in the next Docker Scout refresh before the security table is treated
as current again.

The scan used Docker Scout CVE reports:

<!-- markdownlint-disable MD013 -->

```sh
docker scout cves --platform PLATFORM --format sarif --output FILE registry://perlessentials/perl-essentials:TAG
docker scout cves --platform PLATFORM --only-base --format sarif --output FILE registry://perlessentials/perl-essentials:TAG
docker scout cves --platform PLATFORM --ignore-base --format sarif --output FILE registry://perlessentials/perl-essentials:TAG
```

<!-- markdownlint-enable MD013 -->

When a Scout registry scan failed, the scan was resumed by pulling the platform
explicitly with Docker and scanning
`local://perlessentials/perl-essentials:TAG`. Locally pulled canonical tags were
removed immediately after each tag/platform scan. Three unrelated historical
local tags remained: `v0.7.1-5.44.0`, `codex-2026-06-19_172956`, and
`smoke-2026-06-15_170711`.

### Summary

Counts are Docker Scout SARIF rule counts. `Base` is `--only-base`; `Final` is
`--ignore-base`.

| Tag      | Platform      |  All | Base | Final | Final packages |
| -------- | ------------- | ---: | ---: | ----: | -------------- |
| `5.26.3` | `linux/amd64` |   18 |   18 |     0 | none           |
| `5.26.3` | `linux/arm64` |   18 |   18 |     0 | none           |
| `5.32.1` | `linux/amd64` | 1002 |  831 |   171 | `vim`          |
| `5.32.1` | `linux/arm64` | 1002 |  831 |   171 | `vim`          |
| `5.36.3` | `linux/amd64` |  644 |  584 |    60 | `vim`          |
| `5.36.3` | `linux/arm64` |  644 |  584 |    60 | `vim`          |
| `5.38.5` | `linux/amd64` |  304 |  271 |    33 | `vim`          |
| `5.38.5` | `linux/arm64` |  304 |  271 |    33 | `vim`          |
| `5.40.4` | `linux/amd64` |  304 |  271 |    33 | `vim`          |
| `5.40.4` | `linux/arm64` |  304 |  271 |    33 | `vim`          |
| `5.42.2` | `linux/amd64` |  304 |  271 |    33 | `vim`          |
| `5.42.2` | `linux/arm64` |  304 |  271 |    33 | `vim`          |
| `5.43.9` | `linux/amd64` |  304 |  271 |    33 | `vim`          |
| `5.43.9` | `linux/arm64` |  304 |  271 |    33 | `vim`          |
| `5.44.0` | `linux/amd64` |  304 |  271 |    33 | `vim`          |
| `5.44.0` | `linux/arm64` |  304 |  271 |    33 | `vim`          |
| `codex`  | `linux/amd64` |  308 |  271 |    37 | `vim`, `gawk`  |
| `codex`  | `linux/arm64` |  308 |  271 |    37 | `vim`, `gawk`  |

The architectures produced identical counts for each tag. No final-layer CVE
reported a fixed package version in Docker Scout.

### Notable findings

- Base-image CVEs dominate the report. For current Perl images, Scout reported
  271 CVEs in the official `perl` base image and 33 CVEs outside the base.
- Image format libraries are inherited from the official base image. For
  `5.44.0/linux/amd64`, Scout reported base CVEs for `imagemagick` (9),
  `openexr` (14), `libheif` (17), and `libde265` (10), all with no fixed
  package version reported by Scout.
- Scout reported 11 CVEs against the base `perl` package for `5.44.0`, including
  one critical entry, all with no fixed package version reported. The final
  images locally load `Socket` version `2.041` for both `perl-essentials:5.44.0`
  and `perl-essentials:codex`, so base-package findings for Perl modules should
  be checked against the runtime module actually loaded by Perl before creating
  an exception.
- The final image adds `vim` findings. Current tags report 33 `vim` CVEs:
  4 high, 12 medium, 6 low, and 11 unspecified. Older `5.32.1` and `5.36.3`
  tags report more `vim` CVEs because they carry older image contents.
- The `codex` target adds 4 `gawk` CVEs, all unspecified severity, in addition
  to the same `vim` findings.

### Risk decision

The current decision is to accept the risk and keep the developer-oriented tools
and image format support.

Removing packages inherited from the official Perl base image is not the right
default response. Packages such as ImageMagick, OpenEXR, HEIF, and de265 support
image manipulation workflows that are useful in a local development container,
and the reported CVEs do not by themselves show a reachable exploit path in the
project's expected usage.

Removing `vim` is also not recommended at this time. The image is intended to be
usable as an interactive development environment, not only as a minimal runtime
artifact. Scout reports no fixed Debian package version for the `vim` findings,
so removing the editor would trade away a useful local workflow for a risk
reduction that is not clearly proportional.

The preferred mitigation is:

- rebuild and republish regularly from the current official Perl base images;
- keep CPAN updates in the final image;
- review Docker Scout after each publication;
- investigate critical or high findings that are reachable from normal use;
- use targeted exceptions only after documenting why a CVE is accepted or not
  affected.

### Docker Scout exceptions

Docker Scout exceptions are appropriate for targeted, documented cases. They
should not be used as a blanket suppression for all base-image CVEs.

Acceptable exception candidates:

- `vim` CVEs in final layers when no fixed package is available and the accepted
  risk is the presence of an interactive editor in a development image;
- `gawk` CVEs in the `codex` target when no fixed package is available and the
  finding remains low practical risk for the container's intended use;
- Perl module CVEs reported against the base Debian `perl` package when the
  final runtime demonstrably loads a corrected CPAN-installed module instead.

Each exception should include the CVE, package, affected image or tag family,
reason, review date, and whether the status is accepted risk or not affected.
Prefer narrow Docker Scout exceptions or VEX statements over organization-wide
suppression.

## CycloneDX SBOM

Run `scripts/security-sbom.sh IMAGE local/security-reports` for a local image.
The script resolves the local image ID, generates `sbom.json` with Trivy and
rejects malformed or empty inventories. `sbom-image.txt` records the immutable
image reference; `sbom-scanner.txt` records the generator version.

GitHub validation includes an SBOM for each tested variant and architecture
in its seven-day security artifact. The release workflow generates an SBOM
from each pushed architecture digest before manifest promotion, and retains
it as `sbom-VARIANT-ARCHITECTURE` for seven days. Download release evidence
before expiry for long-term retention. The companion image reference binds
the inventory to the published digest; it is not a signed attestation or an
OCI attachment by itself. Release jobs now additionally sign images and attest
architecture SBOMs with Cosign as described below.

CycloneDX generation is inventory-only, separate from vulnerability scanning.
Coverage depends on Trivy package detection. The license audit and installed
module inventory remain complementary evidence: do not infer complete CPAN,
Codex CLI or RTK coverage from the presence of a valid SBOM. Review actual
component names and PURLs when evaluating coverage.

Local validation on 2026-12-18 generated SBOMs from the validated ARM64 Perl
5.44 and Codex stable/development images. Trivy 0.77.0 detected Debian
components only: CPAN distributions and Codex/RTK were not inventoried as
separate components. Evidence is retained in `local/sbom-validation/`.

## Cosign candidate qualification

The manual `Qualify Cosign candidate` GitHub workflow tests keyless signing
independently of the release workflow. It accepts an existing digest, restricted
to this project's Docker Hub repository. It does not rebuild images, move tags,
or create releases, but does write signatures and SBOM attestations to Docker
Hub and records signing identity in Sigstore's public transparency service.

Run it from a `v` version tag allowed by `dockerhub-production` in the public
repository, using an existing candidate digest
(`sha256:` and 64 hexadecimal digits). The tag must contain this workflow and
its current scripts: earlier tags cannot acquire the change retroactively.
Select that tag in the manual Run workflow form, not `main`. Re-running the
old rejected run keeps its original reference; start a new run instead.
The protected `dockerhub-production`
environment supplies the existing registry credentials. GitHub OIDC permission
is limited to the signing job; no permanent signing key is stored. Cosign
3.1.7 is installed using the SHA-pinned official installer.

The job generates a fresh CycloneDX SBOM for that exact digest, signs the image,
verifies the signature against the exact workflow identity and GitHub issuer,
then attests and verifies the SBOM. Verification errors fail the job. Evidence
is retained for seven days as `cosign-candidate`. A partial failure may leave a
signature without an attestation; a green workflow result is required.

For independent verification, set IMAGE to the exact repository@sha256 digest
and TAG to the version tag used for the successful workflow run:

```sh
identity='https://github.com/M-M-M-M/perl-essentials/.github/workflows/'
identity="${identity}cosign-candidate.yml@refs/tags/$TAG"
cosign verify --certificate-identity "$identity" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com "$IMAGE"
cosign verify-attestation --type cyclonedx --certificate-identity "$identity" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com "$IMAGE"
```

Do not infer that existing releases are signed. The v0.14.2 candidate signature
and CycloneDX attestation were independently verified successfully against
Docker Hub. Local orchestration tests also use a fake Cosign to exercise failure
handling. Signature verification does not establish absence of vulnerabilities
or SBOM completeness.

The first candidate run on v0.14.0 signed the image but its immediate registry
lookup returned exit code 10 (no signatures found). Subsequent independent
Cosign 3.1.7 verification succeeded with the exact tag identity and GitHub issuer.
Verification retries at most six times, five seconds apart. This also covers
temporary visibility of only an older signature, which returns an identity
mismatch instead of exit code 10. Every attempt requires the exact new identity,
issuer and transparency checks. Persistent failures still fail the job.
The v0.14.1 signature was independently verified successfully after the run;
The v0.14.2 candidate completed signing and SBOM attestation successfully.

## Signed release publication

Release jobs sign each pushed architecture digest and attest its CycloneDX SBOM
using GitHub OIDC. Both signature and attestation must verify before the build
job succeeds. Only the build and manifest jobs have `id-token: write`.

Each manifest job first publishes a distinct
`cosign-RELEASE-MODE-PERL-TIMESTAMP` candidate tag, resolves its index digest,
signs it and verifies it before promoting the same index to the usual tags.
Promotion checks that the primary alias resolves to the signed digest. An
unsuccessful index verification leaves only the candidate tag; it does not
update the usual aliases. A failure during alias promotion can leave partial
registry updates and requires operator inspection. Candidate tags are retained
for traceability; no automated registry deletion is performed.

Architecture SBOM artifacts include verification output. Index verification
artifacts are named `signature-index-VARIANT`; retention is seven days. The
SBOM attestations belong to architecture digests, not the combined index.
For release verification, use the commands above with certificate identity
`https://github.com/M-M-M-M/perl-essentials/.github/workflows/docker-publish.yml@refs/tags/TAG`.
Use `cosign verify` on index or architecture digests; use `verify-attestation`
on architecture digests for their CycloneDX inventory.

The manual `scripts/publish.sh` interface is unchanged: index signing is enabled
when `PUBLISH_COSIGN_IDENTITY` is set, as it is in the release workflow. The
first complete signed release was validated independently on 2026-12-19
as recorded below.

When scanning a remote platform index, pass the target explicitly, for example:

```sh
scripts/security-sbom.sh "$IMAGE" local/security-reports remote linux/arm64
```

Release jobs pass their matrix platform to Trivy and preserve it in
`sbom-platform.txt`. Trivy's default remote platform can be AMD64 even on an
ARM64 runner; an ARM64-only index then fails before signature generation.

### Independent verification of v0.15.1

On 2026-12-19, all 30 signed references passed independent Cosign 3.1.7
verification: 10 multi-architecture indexes and 20 architecture indexes.
All 20 architecture CycloneDX attestations also verified successfully: 50
checks passed, none failed. The required certificate identity was the exact
`docker-publish.yml@refs/tags/v0.15.1` workflow in the public repository, with
issuer `https://token.actions.githubusercontent.com`.

The architecture signing subjects are intermediate Buildx OCI indexes containing
an image manifest and its provenance manifest. They differ from the image-only
child digests listed by `imagetools inspect` on the combined index. For SBOM
verification, use the exact reference from the artifact's `sbom-image.txt`.
The combined index signature authenticates its listed child digests; individual
child manifests are not separately signed by this workflow.

Local evidence: `local/cosign-release-verification-v0.15.1/summary.json`,
`targets.json`, `checks.json` and individual verification JSON/log files.

## Weekly vulnerability and risk review

`Weekly vulnerability review` runs each Monday at 07:41 UTC and can also be
started manually. It scans the currently published tags for the eight Perl
versions and both Codex variants, on AMD64 and ARM64, resolving each tag to
an immutable image-manifest digest before scanning. It does not rebuild,
publish, sign or change images. Keep its tag matrix aligned with
`perl-versions.conf` when the supported versions change.

The canonical decision register is [risk-register.json](security/risk-register.json).
Its generated [readable view](security/risk-register.md) lists the owner, review
date and exact approved image scope. The existing maintainer decision accepts
findings without reported corrections for these digests until review. It does
not declare them non-applicable and never hides the raw findings. After a new
release, new image digests require explicit review and a register update;
acceptances are not extended automatically.

A decision due within seven days, an expired decision, a newly observed digest
or a finding with a reported corrective version makes the weekly review job
fail for maintainer attention. A reported version is a reason to check actual
Debian repository availability, not proof that the package is installable.
The workflow summary and `review.json` explain the required review; technical
scanner errors also fail, without reporting a successful security review.
These checks do not block the separate release workflow or renew any decision.
GitHub notifications depend on the maintainer's workflow notification settings.

Update the JSON first, then regenerate and format the Markdown:

```sh
perl scripts/security-risk.pl --render > security/risk-register.md
prettier --write security/risk-register.json
prettier --write --prose-wrap always security/risk-register.md
```

The JSON/Markdown register contains policy metadata and digests, not full scan
reports. Raw reports and diagnostics remain seven-day workflow artifacts only;
no additional long-term archive or report commits are required. Re-running
produces a new observation with the current database, not a reconstruction of
an expired historical report. SBOM attestations and signatures remain in Docker
Hub independently of Actions artifact expiry. CPAN Dependency-Check automation
is deferred until relevant upstream analyzer improvements justify re-evaluation.
