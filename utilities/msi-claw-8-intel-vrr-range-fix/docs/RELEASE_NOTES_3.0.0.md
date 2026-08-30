# MSI Claw Intel VRR Range Fix 3.0.0

Version 3.0.0 begins the next major ClawLab generation. This release keeps the
validated VRR/LFC engine and profile safety model while rebuilding public
diagnostics, support triage and privacy handling.

## Authenticity and immutable release

Version 3.0.0 is intentionally unsigned. Download the ZIP and its separate
SHA-256 file only from the official GitHub release, then verify the archive
before running it. The first publicly published 3.0.0 archive is immutable and
will not be silently replaced. The prepared SignPath Foundation pipeline is
reserved for a future release after external approval and test signing.

## Full support diagnostic

- Adds `RUN_FULL_SUPPORT_DIAGNOSTIC.bat` at the ZIP root.
- Adds a mandatory localized questionnaire for Windows origin, exact custom
  build/preset/modifications, known tools and incident reproduction.
- Uses a context-sensitive question tree: first-party source names are filled
  automatically, irrelevant custom/modification/CRU branches are skipped, and
  single-choice number keys respond immediately without Enter.
- Treats the tools-ever-used list as authoritative: `None` or a list without
  CRU records no CRU history without a duplicate question; selecting CRU asks
  only for the required `reset-all.exe` and restart state.
- Recognizes official Microsoft ISO, MSI preinstalled Windows and official MSI
  recovery as first-party sources.
- Distinguishes full support, documented custom Windows review, undocumented
  custom Windows, conflicting VRR/EDID tools, incomplete questionnaires,
  partial collection and privacy failures.
- Detects contradictions between declarations and targeted read-only evidence,
  including disabled UAC, restricted PowerShell language mode, active foreign
  EDID overrides, known modification tools and explicit deny ACLs on ClawLab
  paths.
- Classifies the recurrent Microsoft Gaming Services deferred proxy cleanup as
  informational only when it is the sole pending operation and its System32
  copy is signed by Microsoft and byte-identical to the active DLL. Other
  pending operations continue to raise the normal restart warning.

## Privacy and data protection

- Collection is offline, read-only and based on a strict whitelist.
- No telemetry, automatic upload, personal-file inspection or general software
  inventory is performed.
- PC names become `CLAW_<MODEL>_1`; users, paths, SIDs and GUIDs are anonymized.
- Identity-field-aware redaction preserves stable MSI enums and product labels
  even when the local PC has a short OEM-style name such as `MSI`.
- Dotted application versions that resemble IPv4 addresses are preserved as
  unambiguous `VERSION_...` evidence while real IP data remains redacted.
- Passwords, secrets, product keys, serial numbers, e-mail, IPv4/IPv6, MAC and
  Wi-Fi identifiers are excluded or redacted.
- Raw answer files, arbitrary registry exports and EDID bytes are never included.
- Raw pending file rename/delete paths are discarded; only anonymized component
  classifications and counts are exported.
- A final fail-closed privacy scan must pass before ZIP creation.
- The user previews every generated file and decides whether to create/share the
  local archive.
- Every diagnostic folder includes a SHA-256 file manifest.

## Localization and packaging

- The complete diagnostic and installer support-policy warnings are available
  in all 34 ClawLab languages.
- `CHECK_STATUS.bat` remains the fast operational check.
- The ZIP keeps stable installers at the root, experimental overclocks in
  `EXPERIMENTAL`, normal restoration in `RECOVERY`, destructive last-resort
  actions in `EMERGENCY`, and the legacy lightweight exports in `DIAGNOSTICS`.
- The complete support policy, privacy specification and diagnostic guide are
  included under `docs`.

## VRR/LFC behavior

- Stable profiles remain 30–120 Hz and official 48–120 Hz.
- The Intel LFC x2 correction remains integrated with every stable and
  experimental profile.
- Documents and diagnoses external `LFC xN` overlays as observations rather
  than Intel-setting readback. Special K currently infers the label from
  observed VBlank divided by mean FPS; a reported x2 at 33 FPS now calls for a
  controlled 32–35 FPS off/on comparison and a full diagnostic, not an
  automatic LFC/profile rewrite.
- Guarded experimental profiles remain 48/30–144, 165, 180 and 192 Hz with the
  existing warning, observation, safe-120 fallback and confirmed persistence
  transaction.
- Exact panel/EDID pinning, restore-before-switch, original VRR/LFC backups,
  task verification, driver readback and fail-closed Recovery remain enforced.
- Matching installers now migrate an exact same stable or fully confirmed
  experimental profile from a recognized historical ClawLab release (1.0.0
  through 2.3.0) after two-boundary identity proof and only when that release
  shipped the requested mode. Schema-1/2 backup records, schema-1 managed
  records and schema-1–4 custom-EDID records are converted without replacing
  the saved original Intel values. Experimental repair requires exact active
  EDID, Intel `EXCELLENT` range and completed-trial proof and does not rerun the
  trial. Pre-managed and pre-LFC releases receive additional exact-active-
  profile/factory-LFC checks.
- Stable profiles always select 120 Hz in Windows; confirmed experimental
  profiles always select their own 144/165/180/192 Hz maximum at confirmation
  and startup.
- Live status now binds the independently read active registry EDID hash before
  same-profile migration proof, including current 30–120 and experimental EDIDs.
- No game injection, executable patching or anti-cheat interaction is added.

## Controller-first desktop refresh

- Removes the former wait for a classic Explorer shell. The helper now waits
  only for DWM composition for at most 1.5 seconds, so Xbox Full Screen
  Experience can start the refresh surface immediately.
- Adds a 60-second autonomous sign-in/resync warm-up that does not require an
  enabled mouse and covers delayed Steam/desktop initialization.
- Records event-driven foreground-window and UI-focus activity, but wakes for
  non-Steam events only while the system cursor is visible. Hidden controller-
  only focus changes are counted and suppressed so they cannot repeatedly
  cause subtle VRR floor/ceiling brightness transitions in Windows or games.
- Keeps the helper active while the foreground window belongs specifically to
  Steam or Steam Big Picture, eliminating post-startup VRR floor/ceiling
  oscillation caused by an idle controller-first Steam shell. The hold ends as
  soon as another application or game takes foreground.
- Ignores hidden/virtual mouse packets instead of allowing them to cancel the
  active sign-in warm-up.
- Decouples native presentation from the current panel cadence with
  `Present(0, 0)` and a private waitable-timer pacer. The target comes from the
  managed profile maximum: 120 Hz for stable modes and the exact
  144/165/180/192 Hz ceiling for an experimental mode. Runtime schema 5 exposes
  target/source/backend, sync interval, Steam hold and suppressed-focus count.
- Retains `AboveNormal` limited-user startup, kernel-event deep idle, no polling,
  no game enumeration/injection and no changes to VRR/EDID/LFC state. Only the
  owner of a foreground-change HWND is checked against the two Steam process
  names.
- Publishes the helper's exact scope in runtime status: DWM-composed desktop
  surfaces are covered, while application-owned Independent Flip/MPO swap
  chains are not overridden. PresentMon validation proved the helper was
  already active near 120 Hz before Steam; Steam's initial CEF surface can
  remain near 60 Hz for roughly six seconds before its final composed surface.
- Rejects global MPO disabling, application compatibility overrides, synthetic
  input and window manipulation. Hardware tests showed that they did not
  shorten Steam's handoff and they would weaken the safety of a system-wide fix.
- Fixes the cursor-engine-only maintenance transaction reaching an
  install-profile property before its own branch. The updater is now covered by
  regression tests and was verified on the reference 30–120 installation with
  `ProfileChanged=False`, `LfcChanged=False` and `EdidChanged=False`.

## Upgrade from 2.3.0 or older

To keep the exact same stable or fully confirmed experimental profile, extract
3.0.0 and run its matching installer directly (`30–120 → 30–120`,
`48–120 → 48–120`, or an exact experimental reinstall such as
`30–144 → 30–144`). Restart Windows and run `CHECK_STATUS.bat`. The installer
verifies and converts the existing state; it does not blindly trust the recorded
version. Historical experimental repair is accepted only when that source
release shipped the exact requested mode and all EDID, Intel range, panel,
backup and completed-trial evidence agrees. It does not repeat a confirmed
overclock trial.

To change profile, recover a pending/unconfirmed/failed experimental trial, or
recover an incomplete/unknown legacy state, run
`RECOVERY\RESTORE_ORIGINAL_VRR.bat` and restart first. Do not use Factory Reset
for a normal upgrade and never manually delete `%LOCALAPPDATA%\ClawLab`.

## Component versions

- Package/coordinator/VRR core: 3.0.0
- Cursor Refresh Helper: 3.0.0
- Intel LFC component: 2.0.7
- Full support diagnostic schema: 1
