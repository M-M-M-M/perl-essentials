# Security risk register

Generated from [risk-register.json](risk-register.json); edit the JSON and
regenerate.

Accepted risks do not suppress findings. New digests, reported corrections and
review deadlines require maintainer review.

## ACCEPT-UNFIXED-2026-12

Decision: accepted_risk  
Owner: repository maintainer  
Review by: 2027-01-11

Maintainer accepts findings without a reported corrective version in the audited
image matrix; no finding is suppressed or declared not affected by this decision

Evidence: [SECURITY.md](../SECURITY.md)

<!-- markdownlint-disable MD013 -->

| Variant     | Platform    | Exact image manifest digest                                               |
| ----------- | ----------- | ------------------------------------------------------------------------- |
| perl-5.26.3 | linux/amd64 | `sha256:af910650f592b17fa56880e6281eb9a6e690f375386082f8f43c53137e766a1d` |
| perl-5.26.3 | linux/arm64 | `sha256:c92623a2c6f0a3c9f2fc78f3f88ffc7fbae93e2e5cc46ff8ca3cee57c28e688b` |
| perl-5.32.1 | linux/amd64 | `sha256:bc23f47cc36eea0bcee62f353df2344eed5325918cf78f53706595f295498407` |
| perl-5.32.1 | linux/arm64 | `sha256:35a2f2c87978a20531cb90b45e449efc25fa0c2d90134814c66cda2e62a0f9bc` |
| perl-5.36.3 | linux/amd64 | `sha256:fff730080c7c5282db81a4ef6a248e5968cebeaba4083ec520e33c061a6a108b` |
| perl-5.36.3 | linux/arm64 | `sha256:65ba943c4586a6159b817907eaebed9f9ab09ac67dc47e4b2daca2d659e4247a` |
| perl-5.38.5 | linux/amd64 | `sha256:0b3ea49636f9e157c341fb5dc40b39b2c1b99d61897c269c76f0912a8935e039` |
| perl-5.38.5 | linux/arm64 | `sha256:092315e9bb9eb572b01844ac8549533d6fef94bfa93cd19eea6e67d8e1756b91` |
| perl-5.40.5 | linux/amd64 | `sha256:1b28bd3f5ad499666a9d684e17adfd1a4e2cc64ef7410cf4011e24a7720fdcb4` |
| perl-5.40.5 | linux/arm64 | `sha256:52c8f0e17a6fe40502167a45c424da8dcb4373b04a4987c4310f0a5ab28ddaa0` |
| perl-5.42.3 | linux/amd64 | `sha256:7bf94ad6c5027c23586c56fd96b52b2ebe1d68a45df8192fcf187ccd208a79e8` |
| perl-5.42.3 | linux/arm64 | `sha256:982aee1fbd377c2864438d01fca4104f562e11a4af7ce7fabc8a97b8e99586c1` |
| perl-5.44.0 | linux/amd64 | `sha256:951a78cba1141de4c61b802a6ce5fe0da88f0eebee26b60ee4b40db3aa69fde2` |
| perl-5.44.0 | linux/arm64 | `sha256:7c670582ed37baf55692f0717d0dfa350ac0d15c9f4365c907487e9601b2d7cf` |
| perl-5.45.5 | linux/amd64 | `sha256:f909c6b48861fe816bab1ca1e1bf3ad3ea3477d931a44a7efb7180c60562e523` |
| perl-5.45.5 | linux/arm64 | `sha256:bc7ed20c470a0e0ae15eb905e439627e0670b1906550629fe84c41098a25d7a5` |
| codex       | linux/amd64 | `sha256:f6ea321405e826fb51187fcee71e1d8b070ba6e80a98a4eb1f883686bd2386f2` |
| codex       | linux/arm64 | `sha256:49ce7da0bf27f858ce62ceb591049bd27c8b0ab5ae1d6068b89659380b98135e` |
| codex-dev   | linux/amd64 | `sha256:8dd67b2de9a37192877c9fc6b1e064744a0ec5a5cc0bb74d2108d2414ce81d1b` |
| codex-dev   | linux/arm64 | `sha256:fc774e8b0496fc3ad0ef0918ce974c670dbc5a74120ba47128b432a657d99208` |
