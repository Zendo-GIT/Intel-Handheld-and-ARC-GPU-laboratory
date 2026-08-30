# ClawLab support policy

This policy applies to ClawLab support requests for the MSI Claw Intel VRR
Range Fix. It does not prevent someone from using the utility at their own
risk. Recovery, Factory Reset, Emergency and Diagnostics remain available
regardless of support eligibility.

## Fully supported Windows sources

`FULL_SUPPORT_ELIGIBLE` requires one of these declared sources and no reported
post-install system modification:

- an official Microsoft Windows ISO;
- the Windows installation preinstalled by MSI;
- official MSI recovery media.

Normal Windows Update, Microsoft Store updates, official MSI updates and signed
Intel driver updates are not treated as custom Windows modifications.

## Custom or modified Windows

A custom Windows installation is reviewable only when the user knows and
records the exact technical changes. This includes:

- the original source and Windows edition/build;
- image builder, modification tool and exact version;
- preset, playbook, answer-file name or exported configuration identity;
- packages, components, services, scheduled tasks and policies changed;
- PowerShell, UAC, WDAC, AppLocker and security-policy changes;
- permissions or ownership changed anywhere in Windows, ProgramData, user
  profiles or the package—not only in ClawLab folders;
- registry, driver, display, VRR and EDID modifications;
- the exact commands or scripts applied after installation.

Descriptions such as “gaming optimization”, “network optimization”,
“debloated”, “privacy tweak” or “telemetry disabled” are not technical change
records. A technically documented custom system receives
`DOCUMENTED_CUSTOM_WINDOWS_REVIEWABLE`; support is best-effort and may still
require reproduction on official Windows.

Undocumented or partially documented custom Windows receives
`UNSUPPORTED_UNDOCUMENTED_CUSTOM_WINDOWS`. ClawLab cannot safely infer the
private choices made by an ISO builder, preset or one-click optimizer.

## Tools that must be declared

The full questionnaire explicitly covers CRU, WinHance, O&O ShutUp10++,
NTLite, Tiny11, AtlasOS, ReviOS, AME, MSMG Toolkit, WinUtil, debloat/privacy
scripts, other VRR/EDID tools, ClawTweaks and any other system-modification
tool. The name, exact version, preset and technical changes are required when a
tool changed the system.

An active incompatible VRR/EDID writer results in
`UNSUPPORTED_CONFLICTING_VRR_EDID_TOOL`. If CRU was ever used on the current
Windows installation, run `reset-all.exe` from the current official CRU
release and restart Windows before installing or collecting a support report.
If CRU was never used, this reset is unnecessary.

ClawTweaks 3.0 or later is the sole supported VRR coexistence exception because
it includes the ClawLab compatibility patch. ClawTweaks is optional and is not
required for the ClawLab fix.

## Diagnostic decision states

- `FULL_SUPPORT_ELIGIBLE` — official, declared unmodified Windows and a complete,
  consistent diagnostic.
- `DOCUMENTED_CUSTOM_WINDOWS_REVIEWABLE` — technically documented custom
  Windows; best-effort manual review.
- `UNSUPPORTED_UNDOCUMENTED_CUSTOM_WINDOWS` — unknown, incomplete or
  contradictory Windows modifications.
- `UNSUPPORTED_CONFLICTING_VRR_EDID_TOOL` — incompatible active or unaccounted
  VRR/EDID state.
- `INCOMPLETE_QUESTIONNAIRE` — mandatory answers or acknowledgements are
  missing.
- `PARTIAL_DIAGNOSTIC` — a critical read-only measurement could not complete.
- `PRIVACY_VALIDATION_FAILED` — the export was stopped because the fail-closed
  privacy scan detected information that must not be shared.

## What is required for support

Run `RUN_FULL_SUPPORT_DIAGNOSTIC.bat`, review the generated files, create the
local ZIP, and provide its `CLAWLAB-yyyyMMdd-HHmmss-RANDOMHEX` Diagnostic ID.
The optional case label is a short user-chosen organizer; it is not an account
name, machine name or tracking identifier.

`CHECK_STATUS.bat` is useful for a quick operational check but does not contain
the support questionnaire, consistency analysis or privacy-validated context.

