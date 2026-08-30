# ClawLab Cursor Refresh Engine source

The primary engine is implemented by
`ClawLabCursorRefreshNativeDxgi.cs`. It owns a native 2×2 Win32 window in the
extreme lower-right corner and presents through a D3D11/DXGI flip-model swap
chain. It clears each backbuffer to alternating opaque black and near-black
values before presenting, so DWM cannot coalesce the frames as unchanged.
Background Raw Input wakes the surface for visible mouse activity. Out-of-
context Windows foreground and UI-focus events provide a second observation
path. Outside Steam, these events wake the engine only while the system cursor
is visible; hidden controller-only focus changes are counted and suppressed to
avoid unnecessary VRR floor/ceiling transitions. The engine presents during a
bounded 60-second sign-in warm-up and for 1.5 seconds after the latest eligible
desktop event. A foreground-change event whose HWND belongs exactly to
`steam.exe` or `steamwebhelper.exe` instead holds the
surface active until another process takes foreground. This prevents idle Steam
or Big Picture from oscillating between the VRR floor and ceiling without
keeping the helper active in a launched game.
While this hold is active, the presentation loop compares only the current
foreground HWND with the tracked Steam HWND. This releases the hold even if
Windows misses a foreground notification or Steam closes unexpectedly.

Every native submission uses DXGI `Present(0, 0)`, decoupling the producer from
the panel's current VRR scan cadence. A private high-resolution waitable timer
paces that active loop to `ExpectedMaximumHz` in the verified managed-mode
record, with current-desktop and 120 Hz fallbacks only when the record cannot be
read. Stable modes therefore target 120 Hz and experimental modes target their
own 144/165/180/192 Hz maximum. Runtime schema 5 reports the target, source,
pacer backend, sync interval and suppressed hidden-focus count. No display
selection or Intel setting is written by this read-only cadence lookup.

Its explicit scope is DWM-composed desktop presentation. It does not and cannot
force an application-owned Independent Flip/MPO swap chain through DWM. A
reference PresentMon Steam-startup trace showed this helper active near 120 Hz
before Steam, followed by an approximately six-second 60 Hz Steam CEF
Independent Flip surface and then Steam's final 116–120 Hz composed surface.
No global MPO disable, application flag, synthetic input or window manipulation
is used to disguise that application-owned transition.

At idle, it stops presenting and blocks on kernel events. There is no polling
loop and no active high-resolution timer request. Hidden or virtual mouse
packets are ignored and never cancel an existing startup/focus interval. The
engine does not inspect ClawTweaks, MSI Center M, games or profile managers. It
resolves only the owner of a newly foreground HWND and compares its process name
with the two Steam client names; it never enumerates background processes.

The dedicated limited-user logon task has no delay and uses Task Scheduler
priority 2 (`AboveNormal`) instead of the background default 7 (`BelowNormal`).
The executable reasserts `AboveNormal` for alternate launch paths without
requesting administrator rights. It waits only for DWM composition, for at most
1.5 seconds, and never waits for a classic Explorer shell. Only that task starts
the helper at logon.

Three named-event channels coordinate the resident process without restarting
it:

- Ready publishes a verified runtime state after initialization;
- Resync recreates the DXGI device/swap chain in place after final Intel/display
  startup verification;
- Shutdown requests cooperative exit before update or removal.

If native D3D11/DXGI initialization fails, the process automatically starts the
isolated compatibility implementation in
`ClawLabCursorRefreshHelperWpf.cs`. This fallback affects only the desktop
surface. It never restores or changes VRR, EDID or Intel LFC.

The engine uses standard Win32, Raw Input, DWM, D3D11 and DXGI APIs only. It
does not enumerate, hook, inject into or monitor game processes, and it does
not modify game files, anti-cheat components, display-driver files or panel
firmware. Hidden cursors suppress mouse and non-Steam foreground/focus-triggered
presentation. The startup warm-up remains autonomous, and the exact foreground
Steam hold provides persistent controller-first coverage without reading
controller packets.

`Build-CursorRefreshHelper.ps1` compiles both source files into the public
single executable with the inbox .NET Framework C# compiler. Its isolated test
arguments use test-specific mutexes, events and runtime-state files so the
native engine can be exercised without touching the installed helper or any
display profile.
