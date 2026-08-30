# MSI Claw Intel VRR Range Fix

![Version](https://img.shields.io/badge/release-3.0.0-blue)
![Stable profiles](https://img.shields.io/badge/stable-30--120_%2F_48--120_Hz-green)
![Experimental maximum](https://img.shields.io/badge/experimental-up_to_192_Hz-orange)

ClawLab 3.0.0 corrects Intel Arc VRR/LFC behavior on exact, pinned internal
panels used by these handhelds:

- MSI Claw A1M;
- MSI Claw 7 AI+;
- MSI Claw 8 AI+;
- MSI Claw 8 EX AI+.

The utility changes global Windows/Intel display state only. It never injects
into, patches, hooks, opens or monitors a game process.

See the [3.0.0 release notes](docs/RELEASE_NOTES_3.0.0.md),
[compatibility](docs/COMPATIBILITY.md), [safety](docs/SAFETY.md),
[support policy](docs/SUPPORT_POLICY.md), [privacy design](docs/PRIVACY.md),
[full diagnostic guide](docs/FULL_DIAGNOSTIC.md), and
[technical details](docs/TECHNICAL_DETAILS.md).

Release 3.0.0 is the designated unsigned build and becomes immutable when first
published. Future signed releases use the repository's deterministic SignPath
pipeline and are governed by the
[Code signing policy](../../CODE_SIGNING_POLICY.md). A valid signed runtime
reports `SignPath Foundation` as its Authenticode publisher; this does not
retroactively apply to 3.0.0.

## ClawLab 3.0 full support diagnostic

`RUN_FULL_SUPPORT_DIAGNOSTIC.bat` is the required support workflow. It first
presents the privacy and support rules, then follows a context-sensitive
question tree. Official Microsoft/MSI sources are labelled automatically;
stock Windows skips custom-build and modification-detail fields entirely.
Technical source, tool, version, preset and change questions appear only when
the preceding answers make them relevant. Single-choice number keys are
accepted immediately without Enter. Free-text fields and the genuine
multi-selection tool list still use Enter to delimit the complete response.
The tool branch explicitly covers CRU, WinHance, O&O ShutUp10++, NTLite,
Tiny11, AtlasOS, ReviOS, AME, MSMG, WinUtil, debloat/privacy scripts, other
VRR/EDID tools and ClawTweaks. This list is the authoritative record of tools
ever used: omitting CRU (or selecting `None`) records `CRU: No` without asking
the same history question again. Selecting CRU asks only whether the required
official `reset-all.exe` cleanup and Windows restart were completed.

After the questionnaire, ClawLab performs a strictly read-only, offline and
whitelisted measurement of the Windows, security-policy, relevant ACL,
Intel/panel/EDID, ClawLab task/runtime and targeted third-party state. It does
not scan personal files or create a general software inventory.

Pending-restart analysis distinguishes actionable Windows servicing/update
work from a verified Microsoft Gaming Services proxy-cleanup loop. When signed,
byte-identical Gaming Services cleanup entries are the only pending operations,
they are reported as an informational benign component state instead of a
misleading restart warning. Any additional or unverified operation keeps the
normal warning. Raw pending-operation paths are never exported.

Before any ZIP is offered, the report is anonymized locally and scanned with a
fail-closed privacy filter. The real PC name becomes
`CLAW_<MODEL>_1` (for example `CLAW_8_AI_PLUS_1`), the user becomes `USER_1`,
paths use environment tokens, and SIDs/GUIDs use relationship-preserving
aliases. Passwords, tokens, product keys, serial numbers, e-mail addresses,
IP/MAC addresses, Wi-Fi identifiers, raw answer files and personal content are
excluded. ClawLab performs no upload: the user previews the generated files and
decides whether to create and share the local ZIP.

Identity fields are handled contextually, so a short OEM-style PC name cannot
alter stable MSI source enums or product/tool labels in the technical report.
Exact dotted application-version fields are retained as `VERSION_...` tokens
so a value such as `3.0.0.0` is not mistaken for an IPv4 address; actual IP
properties and IP addresses in ordinary text remain excluded or redacted.

`CHECK_STATUS.bat` remains the quick operational check. A support request,
however, requires the full diagnostic and its `CLAWLAB-...` Diagnostic ID.

## Stable public profiles

- `INSTALL_30_120_VRR.bat` — ClawLab default 30–120 Hz profile. The 30 Hz
  floor is outside MSI's official 48 Hz minimum but is the primary validated
  ClawLab profile.
- `INSTALL_48_120_VRR.bat` — official Intel/MSI 48–120 Hz panel range.

Both profiles include the Intel LFC x2 correction. It saves the original Intel
low/high-FPS solution flags, disables both as one verified combination, reads
the final state back from the driver, and reapplies it once at sign-in. It does
not install a continuous LFC watcher.

On the exact A1M / Claw 7 AI+ driver state that exposes an immutable OEM
`CUSTOM 30–120` baseline, 3.0.0 can safely install only the 30–120 profile.
The 48–120 and overclock installers remain refused on that path because the
driver will not establish the standard baseline required for their verified
restoration.

## Experimental display-overclock profiles

The `EXPERIMENTAL` folder contains:

| Profile | Classification | Validation |
|---|---|---|
| 48–144 Hz | **Stable Experimental** | Tested on one MSI Claw 8 AI+ Polar Tempest Edition |
| 48–165 Hz | **Unstable Experimental** | Successfully tested on Claw 8 AI+ hardware; panel silicon lottery still applies |
| 48–180 Hz | **Unstable Experimental** | Tested on one MSI Claw 8 AI+ Polar Tempest Edition; panel silicon lottery still applies |
| 48–192 Hz | **Unstable Experimental** | Untested; extreme overclock and panel silicon lottery |
| 30–144 Hz | **Unstable Experimental** | Untested; unofficial 30 Hz floor plus overclock |
| 30–165 Hz | **Unstable Experimental** | Untested; unofficial 30 Hz floor plus overclock |
| 30–180 Hz | **Unstable Experimental** | Untested; unofficial 30 Hz floor plus overclock |
| 30–192 Hz | **Unstable Experimental** | Untested; unofficial 30 Hz floor plus extreme overclock |

“Stable Experimental” is a ClawLab classification, not an MSI specification or
a guarantee for another unit. Every refresh rate above 120 Hz is a display
overclock. Success depends on the individual panel silicon lottery, even when
the model and EDID are identical.

The 192 Hz profiles provide an optional display target that can align with a
48 FPS ×4 frame-generation output. They do not install, enable or guarantee
XeSS/XeFG and remain untested extreme panel overclocks.

### Mandatory guarded overclock test

Every experimental installer enforces the complete safety sequence:

1. It shows the target range, overclock risks and automatic-recovery behavior
   throughout a visible 10-second reading countdown.
2. The user must type `I ACCEPT THE OVERCLOCK RISK` exactly once.
3. The initial elevated installation transaction stages the exact-hash EDID and
   registers a one-time normal-user trial for the next sign-in. A scheduling
   failure rolls the pending EDID and partial trial artifacts back together;
   the limited task runs only from a SHA-256-manifested `%ProgramData%` runtime
   that standard users cannot modify.
4. After restart, no overclock is applied until the user explicitly starts the
   trial from a visible ready dialog. The trial then selects the exact Windows
   maximum and Intel `EXCELLENT` range used by final persistence and displays a
   dedicated animated 30-second observation window. It creates **no VRR, LFC
   or Cursor Helper persistence** during this observation window.
5. It verifies the exact refresh and Intel range again at the end, then attempts
   and verifies a return to the safe 120 Hz mode before asking whether the
   profile should be kept.
6. The experimental profile is committed only after the user confirms that the target
   refresh was reached and remained stable, then accepts the visible UAC prompt.
   The protected runtime applies and verifies VRR first, applies and verifies
   the Intel LFC correction second, and only then accepts the Cursor Refresh
   Helper and normal one-shot persistence as verified terminal state.
7. **No, no answer within 30 seconds, any error, or failed verification enters
   exact saved-state recovery. Windows restarts only after VRR and LFC restore
   proof succeeds. If proof fails, ClawLab does not restart automatically; it
   neutralizes the one-time task when safe, retains the transaction evidence and
   directs the user to Diagnostics and Recovery.**

The screen may flicker, show artifacts or go black during those 30 seconds. If
that happens, wait patiently while the automatic 120 Hz recovery is attempted
and verified. **Do not
power off or reboot during the trial.**

After a successful confirmation, Windows is explicitly set to the chosen
maximum refresh, Intel `EXCELLENT` is verified at the requested range, the same
LFC patch is applied, and normal one-shot sign-in persistence is installed.

## Mandatory pre-install conditions

1. Extract the complete ZIP to a normal folder.
2. **Upgrade from any earlier ClawLab VRR release:** if the installed stable or
   fully confirmed experimental profile is already the exact one you want, run
   that same 3.0.0 installer directly. This includes `30–120 → 30–120`,
   `48–120 → 48–120` and an exact experimental reinstall such as
   `30–144 → 30–144`. The installer recognizes published ClawLab states from
   1.0.0 through 2.3.0 only when that source release actually shipped the exact
   requested profile. It proves the active panel, physical and custom EDID,
   Intel profile/range and original VRR/LFC backups, converts historical
   metadata, then refreshes persistence, diagnostics and the Cursor Refresh
   Helper without replacing the saved original Intel state. An already
   confirmed experimental profile is repaired in place without repeating its
   overclock trial. Releases 1.0.0 and 1.0.1 are accepted only while their exact
   same stable Intel profile is still active; pre-LFC releases must expose
   untouched Intel factory LFC flags. If the requested profile differs, an
   experimental trial is pending/unconfirmed/failed, or any legacy evidence is
   missing/corrupt/inconsistent, run
   `RECOVERY\RESTORE_ORIGINAL_VRR.bat` and complete the restart first. Do not use
   Factory Reset for a normal upgrade and do not delete the ClawLab state
   directory manually.
3. Close games and display-control applications.
4. If Custom Resolution Utility (CRU) has ever been used on this Windows
   installation, download the current official
   [CRU release](https://www.monitortests.com/forum/Thread-Custom-Resolution-Utility-CRU),
   run `reset-all.exe`, and restart Windows before using ClawLab.
   **If CRU has never been used on this Windows installation, no CRU reset is
   needed.**
   ClawLab also inspects the active `EDID_OVERRIDE` registry values. Remaining
   `CRU_*` or other third-party metadata stops installation before ClawLab
   changes the Intel profile or EDID. Do not answer the preflight with `Y`
   until `reset-all.exe` and the required Windows restart are complete.
5. Disable or uninstall every other application that writes, restores,
   synchronizes or reapplies VRR/EDID settings.
6. The only supported coexistence exception is
   [ClawTweaks 3.0 or later](https://github.com/enterTheVoidCode/ClawTweaks),
   which includes the ClawLab VRR compatibility patch. **ClawTweaks is optional
   and is not required for this VRR fix to work.** Earlier ClawTweaks versions
   and every other VRR-writing tool must be disabled.
7. Disconnect every external display during installation and any guarded
   overclock trial. Only the validated internal panel may be active while
   Windows refresh rate is changed.
8. If any different ClawLab profile is installed, successfully run
   `RECOVERY\RESTORE_ORIGINAL_VRR.bat` and complete the restart first.
9. A clean first installation normally starts from Intel Arc Sync `RECOMMENDED`
   or `EXCELLENT`. If the driver instead exposes an unmanaged `CUSTOM` profile,
   ClawLab does not adopt its unknown values. Because current Intel Graphics
   Software builds cannot select these internal profiles manually, the installer
   tries Intel `RECOMMENDED`, verifies fresh readback, and falls back to
   `EXCELLENT` if that driver silently retains `CUSTOM`. Only the first standard
   profile actually confirmed by the driver is saved as the restoration
   baseline. Before the first setter, ClawLab atomically journals the exact
   profile and its panel, GPU, driver and target identity. A failed or
   interrupted normalization restores and verifies that snapshot; an unresolved
   journal blocks installation until Recovery resumes it. The only exception is
   the exact pinned TMA2027 OEM `CUSTOM 30–120` state. It is
   accepted only for `INSTALL_30_120_VRR.bat`, from native 1920×1080 at 120 Hz,
   after exact panel, timing, telemetry and direct Intel-state verification.
   No other custom profile is adopted.

Every installer asks for CRU-cleanup and exclusive VRR-ownership confirmation
before doing anything. Experimental installers then add the separate mandatory
10-second overclock warning and typed risk acknowledgement.

## Strict restore-before-switch interlock

The switch guard applies identically to every supported model and every stable
or experimental profile:

- clean state → any one profile is allowed;
- exact same fully installed stable or confirmed experimental profile from a
  release that shipped it →
  guarded migration/repair/reinstall
  is allowed only when the panel, physical EDID, managed mode and both original
  backups still form one exact identity. Missing managed tasks or payloads may
  be rebuilt without consuming those backups;
- the same stable profile after a narrowly recognized Intel driver reset to
  `RECOMMENDED`/`EXCELLENT` and an allowlisted 30/48/60–120 readback → guarded
  repair is allowed; unknown `CUSTOM`, wrong EDID and unknown ranges are not.
  Any failed repair preserves the original backups and directs the user to
  Recovery;
- an exact same confirmed experimental profile → update/repair without a new
  trial only after exact Intel `EXCELLENT` range, custom EDID, panel, backups
  and clean trial-state proof; a pending, unconfirmed or failed trial is never
  adopted as confirmed;
- an older ClawLab release with the same requested profile → accepted only
  after the complete historical state and original backup pass the migration
  verifier and only if that release shipped the exact profile; unknown versions
  and unverifiable states are refused;
- any profile → any different profile → refused until
  `RECOVERY\RESTORE_ORIGINAL_VRR.bat` succeeds and Windows restarts;
- mixed, legacy, pending or inconsistent state → fail closed and request
  recovery.

This prevents ranges, EDID hashes, LFC backups and startup tasks from different
profiles being combined.

Every stable install/repair explicitly selects **120 Hz** in Windows. Every
confirmed experimental profile and every startup reapplication selects its own
maximum—144, 165, 180 or 192 Hz—rather than leaving Windows at an older 60,
120 or minimum-refresh choice.

## Intel LFC correction

Affected Intel configurations can multiply refresh inside the requested direct
VRR range, for example `60 FPS → 120 Hz` or `68 FPS → 136 Hz`. ClawLab disables
Intel's low- and high-FPS “solutions” only after the managed profile, exact EDID
and range identity verify. Expected status:

```text
CLAWLAB_LFC_FIX_ACTIVE
LowFpsSolutionEnabled  = False
HighFpsSolutionEnabled = False
StartupPersistence     = INSTALLED_ONE_SHOT_AT_LOGON
LfcFixActive            = True
```

This removes Intel refresh multiplication below the selected floor. Traditional
LFC below 30 FPS in a 30 Hz profile, or below 48 FPS in a 48 Hz profile, is
therefore unavailable.

An external overlay label is not a direct readback of those Intel flags.
Special K currently derives `LFC xN` from the ratio between its observed VBlank
rate and mean presented FPS, and displays it when VBlank exceeds FPS by more
than 8 percent. Consequently, `LFC x2` at 33 FPS means that Special K observed
approximately 66 VBlanks/s; it does not by itself identify Intel's low/high-FPS
solutions as the cause. Report that case with a stable 32–35 FPS reproduction,
after the 60-second Cursor Refresh warm-up, both with Special K disabled and
enabled, plus `RUN_FULL_SUPPORT_DIAGNOSTIC.bat`. Do not restore or reapply the
LFC component solely because an overlay shows a multiplier while both direct
Intel flags still read `False`.

## A1M and Claw 7 AI+ telemetry handling

The exact `TMA2027 / TL070FVXS02-0` panel can expose halved floor values through
one Intel Control Library monitor-capability query. The physical 48 Hz floor
may appear as `24–120 Hz`; after a managed 30 Hz profile has loaded, its floor
may appear as `15–120 Hz`. The physical EDID and independently queried active
profile remain 48–120 and 30–120 respectively. Version 3.0.0 recognizes these
values only as telemetry anomalies on the exact pinned Tianma EDID. The 15 Hz
case additionally requires an existing, exact ClawLab 30 Hz managed record and
matching active Intel profile. It never creates, offers or installs a 15 or
24 Hz profile.

Collected A1M drivers can also report an exact OEM `CUSTOM 30–120` profile and
reject both `RECOMMENDED` and `EXCELLENT` setter requests. Version 3.0.0
preserves that state as the original baseline without rewriting it only when
all pinned TMA2027 checks pass. Select **1920×1080 at 120 Hz** in Windows before
running the 30–120 installer; 1080p at 60 Hz remains refused.

## Localized interface

Public launchers automatically use the Windows display language for the same
34 languages supported by Clawptimize: Arabic, Bengali, Chinese, Czech,
Danish, Dutch, English, Filipino, Finnish, French, German, Greek, Hindi,
Hungarian, Indonesian, Italian, Japanese, Korean, Marathi, Persian, Polish,
Portuguese, Punjabi, Romanian, Russian, Spanish, Swahili, Swedish, Tamil,
Thai, Turkish, Ukrainian, Urdu and Vietnamese.

English is the fail-safe fallback. `SELECT_LANGUAGE.bat` can save a manual
choice or return to automatic detection. Technical state identifiers and JSON
diagnostic property names remain English so reports stay comparable worldwide.
The runtime PowerShell code is code-page-independent ASCII and reads the
translation catalog explicitly as UTF-8, so non-Western Windows PowerShell 5.1
code pages do not alter script parsing.
Yes/No confirmations display the local one-letter shortcuts, such as `[Y/N]`
in English and `[O/N]` in French. Press the chosen letter once: **Enter is not
required**. Hosts without direct console-key support retain a text fallback.

Normal double-click launch requests one Windows UAC approval. If a launcher is
already running as administrator, 3.0.0 reuses that verified token and does not
request a redundant second elevation.

ClawLab registers limited interactive tasks through the Windows account name
resolved from that same caller SID, then verifies ownership by SID on readback.
This supports Windows accounts that reject a raw SID in Task Scheduler's XML
`UserId` field. The public launchers already use a bounded execution-policy
bypass; changing a system `RemoteSigned` policy to `Unrestricted` is neither
required nor a fix for task-registration errors.

`CHECK_STATUS.bat` reports physical panel range, Intel monitor telemetry and
the independently selected driver-active range separately. The active profile
must still read back exactly as the requested profile.

## Cursor Refresh Helper

Windows may leave the complete desktop at the VRR floor while only the hardware
cursor moves. Version 3.0.0 uses a native Win32 window and a D3D11/DXGI flip-
model swap chain in the extreme lower-right corner. Every submitted frame
alternates the opaque 2×2 backbuffer between black and a nearly indistinguishable
near-black value, preventing DWM from discarding it as unchanged content.
Background Raw Input wakes the surface for visible mouse movement. Foreground-
window and UI-focus events are recorded, but outside Steam they wake the engine
only while the system cursor is visible. Hidden controller-only focus changes
are deliberately suppressed so they cannot repeatedly force min/max VRR
transitions and subtle brightness flicker in Windows or a launched game. Hidden
or virtual mouse packets are likewise ignored and can no longer cancel the
sign-in warm-up.
When `steam.exe` or `steamwebhelper.exe` owns the actual foreground window, the
engine keeps presenting for as long as Steam remains foreground. This prevents
an idle Steam/Big Picture shell from repeatedly bouncing between the VRR floor
and ceiling without relying on mouse or controller input. The hold is released
as soon as another application or a launched game takes foreground. Outside
that narrow Steam hold, the engine stops after 1.5 seconds without a relevant
desktop event and blocks on kernel events with no polling loop and no high-
resolution timer request.

The native swap chain submits with DXGI sync interval 0 so its cadence cannot
fall into a feedback loop with the panel's current VRR floor. A private
high-resolution waitable timer paces submissions to the exact maximum stored in
the managed profile: 120 Hz for stable profiles and 144/165/180/192 Hz for the
matching experimental profile. It never changes the Windows refresh selection.
Runtime schema 5 exposes the target/source, pacing backend, sync interval,
Steam-hold state and suppressed hidden-focus count. The timer is armed only
while presenting; deep idle remains a kernel event wait with no active cadence.

A dedicated limited-user task launches the native executable directly at
interactive logon, independently of the slower PowerShell, WMI and Intel path.
It has no trigger delay and explicitly uses Task Scheduler priority 2
(`AboveNormal`) instead of the background-task default 7 (`BelowNormal`). The
process also verifies its own `AboveNormal` class without requesting elevation.
No secondary launcher races the dedicated task.
The helper gates only on active DWM composition for at most 1.5 seconds; it does
not wait up to 30 seconds for a classic Explorer shell that may be absent in the
handheld Xbox experience. A bounded 60-second autonomous warm-up begins as soon
as the surface exists and covers Steam and desktop startup without mouse input.
The coordinated pass then verifies VRR and LFC and signals the existing process
to recreate its DXGI swap chain in place. There is no process gap and no
additional VRR/LFC write. If native DXGI initialization fails, only the desktop
helper falls back to the former WPF engine; the managed display profile is
never restored or changed by that fallback.

The helper can refresh DWM-composed desktop surfaces, but it cannot override an
application-owned Independent Flip/MPO swap chain. A startup PresentMon trace
on the reference Claw proved that the helper was already presenting at about
119.5 Hz before Steam appeared; Steam's first `steamwebhelper.exe` swap chain
then ran independently at about 60 Hz for roughly six seconds before its final
composed surface ran at 116–120 Hz. That bounded handoff is Steam/CEF behavior,
not delayed helper initialization. ClawLab deliberately does not disable MPO,
change application compatibility flags, simulate input or manipulate windows:
those attempted approaches did not shorten the handoff and would make a global
display fix less safe.

It performs one foreground-window owner check on Windows foreground changes so
it can recognize only the Steam client. It does not enumerate or inject into
games, monitor background processes, alter Steam, or change VRR/LFC settings.
Elevated always-on-top windows can cover its non-elevated surface; this does not
affect game VRR or the Intel LFC correction.

`UPDATE_CURSOR_REFRESH_ENGINE.bat` upgrades or repairs only this desktop engine
and its direct logon task. It first proves that the existing 3.0.0 managed
profile is consistent and that the active Intel range matches it. It then
reports `ProfileChanged: False`, `LfcChanged: False` and `EdidChanged: False`.
The current 30–120, 48–120 or confirmed experimental profile does **not** need
to be restored, reinstalled or retested for a cursor-engine-only update.

## Status and driver updates

After every installation and Intel graphics-driver update, run
`CHECK_STATUS.bat`. Intel Graphics Software may cache old text; the ClawLab
report queries both Intel interfaces directly and separates capability
telemetry from the selected profile.

Before the final requested restart, a new installation can legitimately report
`*_PENDING_RESTART`, `READY_AT_NEXT_SIGN_IN` and `LfcFixActive: False`. These are
transitional values, not proof of failure. Complete the restart before judging
the final state; afterwards the managed profile and LFC correction must verify
as active and `LfcFixActive` must be `True`.

After a complete restoration, `OverallHealth: CLEAN_NOT_INSTALLED`,
`ManagedMode: NONE` and `ProfileSwitchGuard: CLEAN` are expected. Do not run
Restore again in that state.

`TransactionJournalPresent: True` takes precedence over those individual clean
fields: the overall result is `ATTENTION_REQUIRED` and the transaction action and
phase are displayed. Version 3.0.0 can automatically remove a false journal left
by an experimental scheduling failure only after it independently proves the
complete original VRR/LFC state, absence of trial tasks/runtime and exact
verified terminal LFC provenance. It never adopts a partially restored state.

Recovery also recognizes one narrowly defined legacy-shell case: fresh driver
readback already proves the exact unmanaged Intel factory VRR/LFC state, no
original backup or EDID override exists, and the only remaining managed object
is one provably owned but invalid ClawLab startup task. In that exact state,
`CHECK_STATUS.bat` reports `ORPHANED_DEFAULT_VRR_SHELL_RECOVERABLE` and the
normal 3.0.0 Restore removes only the stale task and its payloads. It does not
write an Intel profile, Windows display mode or EDID. Any mismatch remains
blocked and requires a diagnostic report.

Do not repair while status is `INITIALIZING`; wait up to two minutes and check
again. If the driver update reset the profile, reinstall the **same** profile.
Switching profiles still requires a verified restore and restart.

If only `CursorRefreshHelper` or `DesktopHelperHealth` needs attention while
`CoreVrrAndLfcHealth` is healthy, run `UPDATE_CURSOR_REFRESH_ENGINE.bat` instead
of reinstalling the profile.

Startup profile work is serialized under shared global locks. ClawLab verifies
and reapplies VRR first, then applies and verifies the Intel LFC correction;
the two startup paths cannot race at sign-in.

## Restore and emergency recovery

- `RECOVERY\RESTORE_ORIGINAL_VRR.bat` restores the exact saved Intel VRR/LFC
  state, removes the known ClawLab EDID and tasks, and requires a restart. If
  the saved profile is already active, the redundant Intel driver write is
  skipped and exact readback is still required before cleanup. If a legacy
  package lost its backup but is already at the exact independently verified
  Intel factory state, the same action may remove only its provably owned stale
  startup shell through the bounded no-display-write path described above.
- `RECOVERY\RESTORE_INTEL_LFC_DEFAULTS.bat` restores only the saved Intel
  low/high-FPS flags.
- `EMERGENCY` is reserved for the explicitly named recovery failures.
  `SET_INTEL_LFC_FACTORY_DEFAULTS.bat` uses a resumable intent/finalization
  journal and is only for cases where the exact original LFC backup is truly
  unavailable. Its verified terminal provenance is retained for a future
  clean install.
- `RUN_FULL_SUPPORT_DIAGNOSTIC.bat` is the complete privacy-validated support
  workflow and is the report to use for a new support request.
- `DIAGNOSTICS\EXPORT_STATUS_REPORT.bat` remains the lightweight legacy JSON
  export for a narrowly requested follow-up.

Never delete `%LOCALAPPDATA%\ClawLab` manually. It contains the original values
needed for verified restoration. Unknown CRU or third-party EDID data is never
removed by ClawLab.

Normal restoration is a durable write-ahead transaction: LFC restoration is
prepared while its backup remains recoverable, VRR is restored, the LFC backup
is committed only after exact readback, and terminal provenance is finalized
only after an independent joint proof. Interrupted work is resumable. If the
terminal proof fails, ClawLab keeps the recovery records and does not request an
automatic restart.

## Build

```powershell
.\tools\Build-Release.ps1 -Version 3.0.0
```

The builder parses every PowerShell file, regenerates the helper, verifies all
16 overclock EDID hashes, checks the A1M/Claw 7 telemetry policy, exercises the
complete profile-transition matrix, validates warning/timeout/rollback markers,
and writes a SHA-256 manifest.

## ZIP layout

- Root: stable installers, language selector, quick status, full support
  diagnostic, README, changelog and license.
- `EXPERIMENTAL`: guarded display-overclock installers.
- `RECOVERY`: normal exact-state restoration.
- `EMERGENCY`: explicitly labelled last-resort actions.
- `DIAGNOSTICS`: lightweight legacy status/display exports.
- `scripts`: internal runtime components and the validated offline interface
  catalog for 34 languages.
- `SOURCE`: reproducible source and offline safety tests.
- `docs`: compatibility, safety, technical, support-policy, privacy and full
  diagnostic documentation.
