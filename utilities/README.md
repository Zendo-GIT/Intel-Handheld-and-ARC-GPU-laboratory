# System utilities

System utilities are independent of the game-specific fixes under `games/`.
They operate only on documented Windows or vendor interfaces and keep their own
recovery state.

| Utility | Purpose | Hardware scope |
|---|---|---|
| [MSI Claw Intel VRR Range Fix](msi-claw-8-intel-vrr-range-fix/README.md) | Corrected 30-120 Hz and official Intel/MSI 48-120 Hz profiles, guarded display overclocks and the ClawLab 3.0 offline full support diagnostic | Claw 8 AI+ / 8 EX AI+ with the exact CSW0801 / PN8007QB1-2 EDID; Claw A1M / Claw 7 AI+ with the exact TMA2027 / TL070FVXS02-0 EDID |

Do not apply a display-specific EDID override to a different panel. The VRR
utility refuses unknown hardware and unknown existing overrides.

For support, run `RUN_FULL_SUPPORT_DIAGNOSTIC.bat` from the extracted utility.
It anonymizes the PC as `CLAW_<MODEL>_1`, performs no upload or telemetry and
creates a shareable ZIP only after the user reviews the privacy-validated files.

The 3.0 Cursor Refresh Engine is controller-first: it keeps foreground Steam at
the managed profile maximum without following the current VRR floor, suppresses
hidden non-Steam focus wakes that can cause subtle brightness transitions, and
exports its exact cadence and suppression counters in the full diagnostic.
