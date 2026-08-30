# Release guide

## Build all releases

From a Windows PowerShell prompt at the repository root:

```powershell
.\tools\Build-All-Releases.ps1
```

The command validates the repository and invokes every pinned game and system-utility release builder. Each project keeps its own ignored `dist` directory, and the final ZIPs are also collected in the root `dist` directory with individual `.sha256.txt` files and a shared `SHA256SUMS.txt` manifest.

## Signed ClawLab VRR releases

Release `3.0.0` is the designated unsigned release. Before its first public
publication, build it from the final reviewed source, validate the resulting
archive and record its SHA-256. Once published, do not rebuild it, replace its
assets or imply that it carries a later signature. Starting with the planned
`3.0.1`, the canonical signed artifact must come from
`.github/workflows/clawlab-vrr-signpath-release.yml`, not from a maintainer's
local `dist` folder.

For a production signed release:

1. Complete the full repository validation and merge the exact release commit
   into `master`.
2. Confirm the version in source, documentation and release notes, then create
   and push the exact tag `claw-vrr-vX.Y.Z` from that commit.
3. Open the resulting **ClawLab VRR signed release** workflow and record its URL.
4. Review and manually approve the corresponding production request in
   SignPath. Never approve an unexpected commit, tag, version, file count or
   signing-request origin.
5. Download the `clawlab-vrr-X.Y.Z-signed` GitHub Actions artifact. Verify the
   ZIP and checksum with
   `signing/SignPath-ClawLab/scripts/Verify-SignedRelease.ps1`.
6. Create the GitHub Release from the existing tag and upload only the verified
   signed ZIP and its `.sha256.txt` file. Preserve the workflow and SignPath
   request IDs in the release checklist.
7. From another machine or clean directory, verify the public download,
   Authenticode publisher `SignPath Foundation`, timestamps, internal manifest,
   checksum and GitHub attestation.

The workflow can upload to an already existing release only when repository
variable `CLAWLAB_PUBLISH_SIGNED_RELEASE` is deliberately set to `true`.
Keep it `false` during onboarding and initial test signing so publication
always remains a separate human decision.

The complete onboarding and operational guide is
[`signing/SignPath-ClawLab/TUTORIEL_COMPLET.md`](../signing/SignPath-ClawLab/TUTORIEL_COMPLET.md).

## GitHub release naming

Use game-scoped tags so versions can evolve independently:

- `jwe3-v1.0.0`
- `kena-v1.0.0`
- `ievr-v1.0.0`
- `the-isle-v1.0.0`
- `claw8-vrr-v1.0.1`
- `claw8-vrr-v1.0.2`
- `claw8-vrr-v1.0.3`
- `claw8-vrr-v2.0.0`
- `claw-vrr-v2.1.0`
- `claw-vrr-v2.1.1`
- `claw-vrr-v2.1.2`
- `claw-vrr-v2.2.0`
- `claw-vrr-v2.2.1`
- `claw-vrr-v2.3.0`
- `claw-vrr-v3.0.0`
- future signed releases: `claw-vrr-v3.0.1` and later

Attach only the matching ZIP and checksum from `dist`. Do not attach the entire repository, source captures, backups, or publication workspace.

## Publishing the initial releases

Push the repository first, then create these releases from the GitHub **Releases** page. The tag, title, ZIP name, and capitalization must match exactly because the README download buttons use immutable asset URLs.

| Tag | Suggested title | Assets to upload |
|---|---|---|
| `jwe3-v1.0.0` | `JWE3 Intel Arc Water Glitch Fix 1.0.0` | `JWE3-Intel-Arc-Water-Glitch-Fix-1.0.0.zip` and its `.sha256.txt` file |
| `kena-v1.0.0` | `Kena Intel Arc Water Flash Fix 1.0.0` | `Kena-Intel-Arc-Water-Flash-Fix-1.0.0.zip` and its `.sha256.txt` file |
| `ievr-v1.0.0` | `IEVR Offline Stutter Fix 1.0.0` | `IEVR-Offline-Stutter-Fix-1.0.0.zip` and its `.sha256.txt` file |
| `the-isle-v1.0.0` | `The Isle Evrima MSI Claw Performance Fix 1.0.0` | `The-Isle-Evrima-MSI-Claw-Performance-Fix-1.0.0.zip` and its `.sha256.txt` file |
| `claw8-vrr-v1.0.1` | `MSI Claw 8 AI+ / 8 EX AI+ VRR Range Fix 1.0.1` | `MSI-Claw-8-Intel-VRR-Range-Fix-1.0.1.zip` and its `.sha256.txt` file |
| `claw8-vrr-v1.0.2` | `MSI Claw 8 AI+ / 8 EX AI+ VRR Range Fix 1.0.2` | `MSI-Claw-8-Intel-VRR-Range-Fix-1.0.2.zip` and its `.sha256.txt` file |
| `claw8-vrr-v1.0.3` | `MSI Claw 8 AI+ / 8 EX AI+ VRR Range Fix 1.0.3` | `MSI-Claw-8-Intel-VRR-Range-Fix-1.0.3.zip` and its `.sha256.txt` file |
| `claw8-vrr-v2.0.0` | `MSI Claw 8 AI+ / 8 EX AI+ VRR Range Fix 2.0.0` | `MSI-Claw-8-Intel-VRR-Range-Fix-2.0.0.zip` and its `.sha256.txt` file |
| `claw-vrr-v2.1.0` | `MSI Claw Intel VRR Range Fix 2.1.0` | `MSI-Claw-Intel-VRR-Range-Fix-2.1.0.zip` and its `.sha256.txt` file |
| `claw-vrr-v2.1.1` | `MSI Claw Intel VRR Range Fix 2.1.1` | `MSI-Claw-Intel-VRR-Range-Fix-2.1.1.zip` and its `.sha256.txt` file |
| `claw-vrr-v2.1.2` | `MSI Claw Intel VRR Range Fix 2.1.2` | `MSI-Claw-Intel-VRR-Range-Fix-2.1.2.zip` and its `.sha256.txt` file |
| `claw-vrr-v2.2.0` | `MSI Claw Intel VRR Range Fix 2.2.0` | `MSI-Claw-Intel-VRR-Range-Fix-2.2.0.zip` and its `.sha256.txt` file |
| `claw-vrr-v2.2.1` | `MSI Claw Intel VRR Range Fix 2.2.1` | `MSI-Claw-Intel-VRR-Range-Fix-2.2.1.zip` and its `.sha256.txt` file |
| `claw-vrr-v2.3.0` | `MSI Claw Intel VRR Range Fix 2.3.0` | `MSI-Claw-Intel-VRR-Range-Fix-2.3.0.zip` and its `.sha256.txt` file |
| `claw-vrr-v3.0.0` | `MSI Claw Intel VRR Range Fix 3.0.0 — Controller-First Refresh, Direct Upgrades & Private Diagnostics` | `MSI-Claw-Intel-VRR-Range-Fix-3.0.0.zip` and its `.sha256.txt` file |

For each release:

1. Select **Draft a new release**.
2. Enter the exact tag from the table and create it from `master`.
3. Use the suggested title.
4. Copy the relevant game changelog and safety warning into the description.
5. Upload only the matching ZIP and `.sha256.txt` file from the root `dist` directory.
6. Publish the release and test its direct download button from the root README.

Do not mark unrelated releases as **Latest** interchangeably. The project-scoped tags and direct asset URLs are the stable distribution identifiers.

## Nexus Mods

Nexus descriptions and checklists are maintained in each project's publication documentation, not embedded as extra main-file archives. The VRR utility includes an optional Nexus draft at `utilities/msi-claw-8-intel-vrr-range-fix/docs/NEXUS_MODS.md`; GitHub remains its canonical source and issue tracker.
