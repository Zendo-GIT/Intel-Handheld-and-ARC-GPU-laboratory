# GitHub and SignPath configuration

This page lists the account-side values that cannot be committed to source.
Complete it only after SignPath Foundation accepts the project.

## 1. Secure the accounts

- Enable multi-factor authentication on the `Zendo-GIT` GitHub account.
- Enable multi-factor authentication on the SignPath account.
- Store recovery codes offline.
- Do not create, download or request a PFX for this workflow. SignPath retains
  the certificate private key in its HSM.

## 2. Create the SignPath project

Names in the SignPath interface can change slightly. Use these stable values
where SignPath lets you choose a slug:

| Item | Value |
|---|---|
| Project display name | `ClawLab MSI Claw Intel VRR Range Fix` |
| Project slug | `clawlab-vrr` |
| Repository | `https://github.com/Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory` |
| Artifact configuration slug | `clawlab-vrr-release` |
| Test signing policy slug | `test-signing` |
| Release signing policy slug | `release-signing` |
| Release publisher | `SignPath Foundation` (hard-coded production allowlist) |

Add SignPath's predefined `GitHub.com` trusted build system to the SignPath
organization and link it to this project. Install/authorize the official
SignPath GitHub App for this repository if the onboarding page requires it.
Enable origin verification for the release policy and restrict production
signing to the canonical repository and release branch/tag policy provided by
SignPath. Production requests must require manual approval.

Open the certificate used by `test-signing` and copy its exact subject Common
Name/simple name and complete 40-hex SHA-1 thumbprint. A normal test certificate
is self-signed and therefore not trusted by Windows. The workflow pins those two
values, accepts only the specific untrusted-chain status during test signing,
and refuses to turn that result into a production release.

Import the complete contents of
`.signpath/artifact-configurations/clawlab-vrr-release.xml` as the artifact
configuration. Do not simplify its file counts or change them to unbounded
wildcards. If SignPath assigns different policy slugs, keep those assigned
slugs and put them in the GitHub variables below; no workflow edit is needed.

## 3. Create a submit-only API token

Create a SignPath API token for a user/service identity that can submit signing
requests for this project and the selected policies. It should not administer
the SignPath organization or certificates. Copy it once into GitHub Actions
secrets, then remove any plaintext copy.

Only this repository secret is needed:

| GitHub Actions secret | Value |
|---|---|
| `SIGNPATH_API_TOKEN` | The SignPath submitter API token |

The current SignPath GitHub Action v2 does **not** define a
`SIGNPATH_EXTENDED_VERIFICATION_TOKEN`. Do not create that obsolete extra
secret.

GitHub path:

1. Repository **Settings**.
2. **Secrets and variables** → **Actions**.
3. **Secrets** tab → **New repository secret**.
4. Name it exactly `SIGNPATH_API_TOKEN` and paste the token.

## 4. Add repository variables

In the same page, open **Variables** and add:

| Variable | Initial value | Purpose |
|---|---|---|
| `SIGNPATH_ENABLED` | `false` | Master kill switch while onboarding |
| `SIGNPATH_ORGANIZATION_ID` | Value supplied by SignPath | Organization identifier, not a secret |
| `SIGNPATH_PROJECT_SLUG` | `clawlab-vrr` | Project selected by the workflow |
| `SIGNPATH_TEST_POLICY_SLUG` | `test-signing` | Manual workflow test requests |
| `SIGNPATH_RELEASE_POLICY_SLUG` | `release-signing` | Tag-triggered production requests |
| `SIGNPATH_TEST_EXPECTED_SIGNER` | Exact test-certificate Common Name | Test signer identity allowlist |
| `SIGNPATH_TEST_CERTIFICATE_THUMBPRINT` | Exact 40-hex SHA-1 thumbprint | Pins the untrusted test certificate |
| `CLAWLAB_PUBLISH_SIGNED_RELEASE` | `false` | Prevent automatic public publication |

Keep `SIGNPATH_ENABLED=false` until the XML, policies and API token are all
configured. Change it to `true` immediately before the first manual test.

## 5. Repository rules

Create an active branch ruleset for `master`:

- block force pushes;
- block branch deletion;
- require the existing repository validation status check before merge;
- require conversation resolution for pull requests;
- restrict bypass as far as the current GitHub plan safely permits.

Create a tag ruleset matching `claw-vrr-v*` that blocks tag updates and
deletion. Release tags are immutable evidence.

This is currently a single-maintainer project. Do not enable a mandatory
independent approval rule that makes legitimate maintenance impossible and do
not invent an approver. If another trusted maintainer joins, require at least
one independent approval for signing-boundary changes and list the real role in
`CODE_SIGNING_POLICY.md`.

## 6. GitHub Actions permissions

The signing workflow declares its own minimum job permissions:

- `actions: read` for SignPath's trusted artifact verification;
- `contents: write` only for the optional release upload step;
- `id-token: write` and `attestations: write` for GitHub provenance.

All external actions are pinned to complete commit hashes. Do not replace them
with floating `@main` references. Review an upstream action before changing a
pin.

## 7. Final switch-on

After all settings are saved:

1. confirm the public `CODE_SIGNING_POLICY.md` link works;
2. confirm the workflow is visible under GitHub **Actions**;
3. set `SIGNPATH_ENABLED=true`;
4. run a manual test-signing request as described in the tutorial;
5. leave `CLAWLAB_PUBLISH_SIGNED_RELEASE=false` until at least one complete
   test and independent download verification pass.
