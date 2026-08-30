# SignPath Foundation application text

Use this as source text for the application at <https://signpath.org/apply>.
The live form can change, so paste each block into the closest matching field.
Enter the maintainer's private contact address only in SignPath's private form;
do not add it to this repository.

## Project identity

**Project name**

```text
ClawLab MSI Claw Intel VRR Range Fix
```

**Repository / project URL**

```text
https://github.com/Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory
```

**Source subdirectory**

```text
utilities/msi-claw-8-intel-vrr-range-fix
```

**License**

```text
MIT License (OSI approved). The repository and the complete requested signing
scope contain no proprietary source code or proprietary redistributed binary.
```

**Current released build**

```text
https://github.com/Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory/releases/tag/claw-vrr-v3.0.0
```

## Short description

```text
ClawLab MSI Claw Intel VRR Range Fix is a free, open-source Windows utility for
exactly validated MSI Claw internal panels. It installs reversible Intel Arc
VRR/LFC profiles, provides strict panel and EDID validation, transactional
recovery, a desktop refresh helper and an offline privacy-validated support
diagnostic. It does not inject into games, bypass security controls, bundle
drivers, or redistribute proprietary software.
```

## Why code signing is requested

```text
The utility contains first-party PowerShell/VBScript runtime files and one
first-party .NET Framework desktop helper that users run with administrator
approval to make documented display configuration changes. Authenticode
signing will let users verify the publisher and integrity of the exact runtime
files and will strengthen the existing SHA-256, recovery and fail-closed safety
model. We are requesting signing only for future releases; the existing 3.0.0
archive will remain unchanged and unsigned.
```

## Full technical and policy description

```text
The requested SignPath project is limited to the ClawLab MSI Claw Intel VRR
Range Fix within a larger MIT-licensed laboratory repository. Other repository
projects are explicitly outside this signing configuration.

The signing artifact is built entirely from the public repository by a pinned
GitHub Actions workflow on a GitHub-hosted Windows runner. The workflow verifies
a pinned Microsoft Roslyn compiler package by exact SHA-256 and Microsoft
Authenticode signature, builds the only executable twice and requires
byte-identical output, runs the complete PowerShell 5.1 and PowerShell 7 test
suite, and creates the unsigned archive twice with identical output.

The artifact configuration permits exactly 22 first-party runtime files:
one PE executable, 18 PowerShell scripts and three VBScript files. It enforces
the helper's product name, company name, original filename and release version.
Any unexpected executable, extension, path, version, signature or file count
fails before signing. Test-policy output is pinned to the exact self-signed test
certificate name and thumbprint, labelled not for distribution, and cannot be
finalized as a release. After production signing, the workflow requires a valid
Windows Authenticode chain, the exact SignPath Foundation publisher and every
timestamp, then creates an internal SHA-256 manifest, a release checksum and
GitHub build-provenance attestations.

The project is already released, actively maintained and fully documented.
System changes and exact restoration paths are announced before installation.
The utility includes normal restoration and clearly separated emergency
recovery. It does not include malware, potentially unwanted behavior, security
circumvention, vulnerability exploitation, anti-cheat bypasses, network
injection, telemetry or automatic uploads.

End-user diagnostics are read-only, offline, locally anonymized, privacy-scanned
and previewed before the user may choose to create a ZIP. The program will not
transfer information to networked systems unless specifically requested by the
user or operator. The separate release CI sends only the project build artifact
and GitHub-provided origin metadata to SignPath.

The project currently has one maintainer, Zendo-GIT, who is the committer,
reviewer and signing approver. We state this honestly rather than inventing an
independent team member. External contributions are reviewed by the maintainer,
every production signing request receives the manual approval required by
SignPath Foundation, and MFA is enabled for GitHub and will be enabled for
SignPath. The public Code signing policy documents roles, build controls,
privacy, verification and incident response.
```

## Signing scope

```text
Sign only files produced from this repository under the packaged path
MSI-Claw-Intel-VRR-Range-Fix/scripts:
- exactly one ClawLab-Cursor-Refresh-Helper.exe;
- exactly 18 first-party .ps1 files;
- exactly three first-party .vbs files.

Do not sign batch launchers, documentation, third-party files, other laboratory
projects or any file outside the version-controlled artifact configuration.
```

## Maintainer and roles

```text
Maintainer / committer / reviewer / signing approver: Zendo-GIT
GitHub profile: https://github.com/Zendo-GIT
GitHub repository owner: Zendo-GIT
```

## Public policies

```text
Code signing policy:
https://github.com/Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory/blob/master/CODE_SIGNING_POLICY.md

Security policy:
https://github.com/Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory/blob/master/SECURITY.md

Utility privacy policy:
https://github.com/Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory/blob/master/utilities/msi-claw-8-intel-vrr-range-fix/docs/PRIVACY.md

Utility safety and recovery documentation:
https://github.com/Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory/tree/master/utilities/msi-claw-8-intel-vrr-range-fix/docs
```

## Important honesty note

Do not claim that SignPath already signs the project, that SmartScreen warnings
are already gone, or that branch rules are enabled until those steps are truly
complete. If SignPath asks about the wider multi-project repository, explain
that its other projects are MIT licensed but are outside the certificate and
artifact configuration. Offer a dedicated VRR-only repository only if SignPath
requires that separation; do not conceal the current repository layout.
