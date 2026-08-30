# ClawLab SignPath onboarding kit

This folder contains the complete, reviewable preparation for signing future
MSI Claw Intel VRR Range Fix releases through SignPath Foundation.

## Current state

- Local deterministic build and signing-bundle preparation: **validated**.
- SignPath artifact configuration XML: **validated against SignPath's v1 XSD**.
- Exact signing scope: **1 EXE + 18 PS1 + 3 VBS**.
- Existing 3.0.0 release: **frozen and unsigned**.
- First intended signed candidate: **3.0.1**.
- SignPath Foundation approval and account-side configuration: **still require
  the maintainer's own account, MFA and acceptance**.

No private key, PFX, certificate password, personal name or personal contact
address belongs in this folder. SignPath retains the certificate private key
in its HSM. GitHub stores only the API submission token as an encrypted Actions
secret.

## Start here

1. Read [TUTORIEL_COMPLET.md](TUTORIEL_COMPLET.md).
2. Copy the relevant application text from
   [CANDIDATURE_SIGNPATH.md](CANDIDATURE_SIGNPATH.md).
3. After acceptance, follow [CONFIGURATION_GITHUB.md](CONFIGURATION_GITHUB.md).
4. Use [CHECKLIST.md](CHECKLIST.md) for onboarding and
   [RELEASE_CHECKLIST_TEMPLATE.md](RELEASE_CHECKLIST_TEMPLATE.md) for every
   signed release.
5. Review the completed local [VALIDATION_REPORT.md](VALIDATION_REPORT.md).

## Prepared trust-boundary files

| File | Purpose |
|---|---|
| `.github/workflows/clawlab-vrr-signpath-release.yml` | Trusted GitHub-hosted build, SignPath request, verification and provenance |
| `.signpath/artifact-configurations/clawlab-vrr-release.xml` | Exact SignPath signing allowlist and PE metadata restrictions |
| `scripts/Install-PinnedRoslyn.ps1` | Hash- and signature-verified deterministic compiler bootstrap |
| `scripts/Prepare-SignPathBundle.ps1` | Fail-closed unsigned bundle creation |
| `scripts/Verify-SignPathTestBundle.ps1` | Pins and verifies the non-distributable self-signed test certificate |
| `scripts/Finalize-SignPathRelease.ps1` | Post-signing signature, timestamp, manifest and ZIP validation |
| `scripts/Verify-SignedRelease.ps1` | Maintainer/end-user verification command |
| `scripts/Test-SignPathKit.ps1` | Offline structural checks and optional full integration test |
| `CODE_SIGNING_POLICY.md` | Public project policy required for SignPath Foundation onboarding |

Local test output is written under `out/`, which is ignored by Git. Public
signed artifacts must come from the trusted GitHub Actions workflow.
