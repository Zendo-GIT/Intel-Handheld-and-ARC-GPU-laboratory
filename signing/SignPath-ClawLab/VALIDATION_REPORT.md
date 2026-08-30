# ClawLab SignPath kit validation report

Validation date: 2026-08-26

This report covers the source-side preparation only. It is not evidence of a
SignPath Foundation certificate or completed production signature; those remain
external onboarding steps.

## Results

| Control | Result |
|---|---|
| SignPath artifact XML parsed | PASS |
| Artifact XML validated against the current official SignPath v1 XSD | PASS |
| GitHub workflow YAML parsed | PASS |
| SignPath GitHub Action v2 inputs checked against its pinned `action.yml` | PASS |
| Every external GitHub Action pinned to a full 40-hex commit | PASS |
| Signing-kit scripts parsed in Windows PowerShell 5.1 | PASS |
| Signing-kit scripts parsed in PowerShell 7.6.4 | PASS |
| Complete utility test suite in Windows PowerShell 5.1 | PASS |
| Complete utility test suite in PowerShell 7.6.4 | PASS |
| Root repository validation | PASS |
| Exact signing scope (`1 EXE / 18 PS1 / 3 VBS`) | PASS |
| Nested runtime-signable file rejection | PASS |
| Unsigned bundle rejected by production finalizer | PASS |
| Unsigned bundle rejected by test-certificate verifier | PASS |
| Private first-name scan across repository text | PASS — no match |
| Git whitespace/error check | PASS |

## Deterministic build evidence

- Compiler package: `Microsoft.Net.Compilers.Toolset.Framework 4.14.0`
- Package SHA-256:
  `070912A960C1533E6885A791FD5C8A6497BACFDE6F6B75C12A2D11AFCCB81249`
- Compiler Authenticode chain: `Valid`, Microsoft Corporation organization
- Helper built in two different output paths: byte-identical
- Current deterministic helper SHA-256:
  `1FC7868D5832295B626115B36D5FC6F79469A72200C903733F210C33084958A5`
- Current 3.0.0 onboarding-only unsigned signing-bundle SHA-256:
  `79164920B7C5208D24240CE2D131A51929C33E41CBE2DD4375A79B9684A483D0`
- The same unsigned bundle was generated twice with identical bytes.

These hashes describe the tested source revision. Any legitimate source,
version or packaged-document change must produce a new bundle hash and be
reviewed; it is not an error for a future 3.0.1 hash to differ.

## Production checks still pending

- SignPath Foundation project acceptance;
- SignPath account MFA and project/policy configuration;
- real test-certificate signing with pinned Common Name and thumbprint;
- real production signing with publisher `SignPath Foundation`;
- final GitHub provenance verification;
- clean public-download verification for 3.0.1.

Use [CHECKLIST.md](CHECKLIST.md) to complete and record those steps.
