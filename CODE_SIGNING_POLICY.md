# Code signing policy

Free code signing is provided by [SignPath.io](https://about.signpath.io/),
certificate by [SignPath Foundation](https://signpath.org/).

## Signed-project scope

The SignPath configuration is restricted to future releases of the
[MSI Claw Intel VRR Range Fix](utilities/msi-claw-8-intel-vrr-range-fix/README.md).
It does not authorize signing unrelated laboratory projects, third-party
software or files that were not produced from this repository.

Release `3.0.0` is the designated unsigned release. Its first public archive
must be built from the final reviewed source and recorded with its SHA-256;
after publication, that exact archive is frozen and will never be silently
replaced. The intended first signed release is `3.0.1`, after SignPath
Foundation approves the project and the complete test-signing procedure
succeeds.

An accepted file is expected to report `SignPath Foundation` as its Windows
Authenticode publisher. This is the certificate holder's name, not a claim
that SignPath Foundation authored, maintains or endorses the utility.

## Team roles

The project currently has one maintainer and does not invent a second reviewer
or approver:

- committer and reviewer: [Zendo-GIT](https://github.com/Zendo-GIT);
- release signing approver: [Zendo-GIT](https://github.com/Zendo-GIT).

External pull requests must be reviewed by the maintainer. Every production
signing request also requires the manual approval required by SignPath
Foundation. Multi-factor authentication is required for repository and
SignPath access.

## Build and signing controls

The trusted release path is
`.github/workflows/clawlab-vrr-signpath-release.yml`. It applies these controls:

1. The build runs on a GitHub-hosted Windows runner from an exact repository
   commit. Production signing is accepted only for a `claw-vrr-vX.Y.Z` tag
   reachable from `master` or `main`.
2. Third-party GitHub Actions are pinned to full commit hashes.
3. The helper compiler is the pinned
   `Microsoft.Net.Compilers.Toolset.Framework 4.14.0` package. Its NuGet
   SHA-256 and Microsoft Authenticode signature are both verified before use.
4. The native helper is compiled twice and must be byte-identical. The
   unsigned ZIP is also generated twice and must be byte-identical.
5. The signing input must contain exactly one first-party PE executable,
   18 first-party PowerShell scripts and three first-party VBScript files.
   Unexpected executables, file types, paths, versions or pre-existing
   signatures fail closed.
6. SignPath signs only those allowlisted runtime files. Batch launchers and
   documentation are not Authenticode-capable and are protected by the final
   package manifest and release checksum instead.
7. After signing, every Authenticode chain, publisher and timestamp is checked.
   Only then is the internal `FILES_SHA256.txt` manifest created.
8. The final ZIP and checksum receive GitHub build-provenance attestations.
   A signed artifact is published only after the workflow and human release
   checks succeed.

Manual workflow dispatches use a separate SignPath test policy. Its self-signed
certificate is pinned by exact Common Name and SHA-1 thumbprint, but is not
trusted for distribution. The workflow labels that output
`TEST_CERTIFICATE_NOT_FOR_DISTRIBUTION` and cannot create a final release ZIP or
production provenance from it. Only an immutable release tag can select the
production certificate path, whose publisher is hard-coded as
`SignPath Foundation` and whose Windows trust status must be `Valid`.

The XML signing boundary is version-controlled at
`.signpath/artifact-configurations/clawlab-vrr-release.xml`. Changes to the
workflow, compiler bootstrap, artifact configuration or release builder are
security-sensitive release changes.

## Privacy policy

The MSI Claw Intel VRR Range Fix will not transfer any information to other
networked systems unless specifically requested by the user or the person
installing or operating it. Its support diagnostic is offline, locally
anonymized, previewed by the user and never uploaded automatically. See the
[complete privacy design](utilities/msi-claw-8-intel-vrr-range-fix/docs/PRIVACY.md).

The GitHub release workflow is separate from the installed utility. It sends
only the project build artifact and GitHub-supplied origin metadata to the
configured SignPath service for signing. It never receives or submits an end
user diagnostic.

## Verification by users

For a signed release, verify all three layers:

```powershell
.\signing\SignPath-ClawLab\scripts\Verify-SignedRelease.ps1 `
  -ReleasePath .\MSI-Claw-Intel-VRR-Range-Fix-3.0.1.zip `
  -ChecksumPath .\MSI-Claw-Intel-VRR-Range-Fix-3.0.1.zip.sha256.txt
```

The command checks the outer checksum, every internal manifest entry, every
runtime Authenticode signature, the expected publisher and timestamps. If the
GitHub CLI is installed, add `-VerifyGitHubAttestation` to verify provenance
against this repository as well.

A valid code signature proves publisher identity and that the signed bytes
were not altered after signing. It does not guarantee immediate Microsoft
SmartScreen reputation and it is not a substitute for the project's hardware,
safety and support checks.

## Key and incident handling

The SignPath Foundation private key is generated and retained in SignPath's
hardware security module; the repository does not contain a PFX, private key or
certificate password. API tokens are stored only as GitHub Actions secrets.

If a signing token, maintainer account, workflow or signed artifact may be
compromised:

1. set repository variable `SIGNPATH_ENABLED` to `false`;
2. revoke and rotate the SignPath API token;
3. stop publication and preserve the affected workflow evidence;
4. report the incident through a GitHub private security advisory and contact
   SignPath when certificate misuse may have occurred;
5. identify every affected tag, hash and signing-request ID before resuming.

Never delete, overwrite or quietly replace an affected release. Publish an
explicit advisory and corrected version.
