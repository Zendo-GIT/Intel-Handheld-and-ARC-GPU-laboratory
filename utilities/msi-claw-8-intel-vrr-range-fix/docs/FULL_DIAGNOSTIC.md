# Full support diagnostic

Use `RUN_FULL_SUPPORT_DIAGNOSTIC.bat` when requesting support. The workflow is
localized in all 34 ClawLab languages and does not require administrator rights
because every automated measurement is read-only.

## Workflow

1. Read and accept the privacy notice.
2. Confirm that no personal information will be entered into free-text fields.
3. Read the support policy and declare whether the Windows source/modifications
   meet it. A negative answer does not block collection; it marks the result as
   unsupported so Recovery and evidence remain available.
4. Optionally enter a case label containing only letters, digits, `_` or `-`.
5. Select the Windows source: official Microsoft ISO, MSI preinstalled Windows,
   official MSI recovery, other or unknown. First-party source labels are filled
   automatically; only `other` asks for a source name/version.
6. Declare whether Windows was modified. `No` on a first-party source removes
   all exact-change, build-tool, preset and technical-change follow-ups.
7. For a custom source or declared post-install modification, declare whether
   the exact changes are known. Detailed build tool/version, preset, categories
   and technical changes are requested only after `yes`; saying `no` or
   `unknown` records that state without demanding information the user cannot
   provide. Marketing summaries remain insufficient documentation.
8. Declare every known modification/VRR/EDID tool and its exact version, preset
   and technical changes. This list is the single authoritative declaration of
   tools ever used. Omitting CRU, including by selecting `none`, records CRU as
   not used and does not repeat the CRU-history question. Selecting CRU records
   prior use automatically and asks only whether official `reset-all.exe` plus
   the required Windows restart were completed. Conflicting-tool questions
   appear only when the selected context makes them applicable.
9. Describe the target profile, failure, reproduction steps, driver/restart
   history and actions already tried.
10. ClawLab performs the offline read-only measurement, consistency analysis and
    support classification.
11. ClawLab anonymizes the result, performs a fail-closed leak scan, displays the
    eligibility and file list, and asks whether to create the local ZIP.

Every single-choice numeric answer is accepted on key press without Enter.
Enter remains necessary only for free text and the tool list, where it marks the
end of a potentially multi-value response.

## Automated measurements

The script checks Windows/OEM/recovery/pending-restart state, selected security
policies and required services, relevant ACL summaries, targeted tool evidence,
active EDID override count, Intel GPU/driver, internal panel/EDID hashes,
ClawLab VRR/LFC health, owned scheduled tasks, recovery artifacts and the
whitelisted Cursor Refresh runtime identity/counters. Runtime data includes the
managed cadence target/source, pacing backend, Steam hold and hidden mouse/focus
suppression counts; it contains no window titles or process list.

The report also records how external LFC observations must be interpreted.
Special K's `LFC xN` label compares measured VBlank frequency with mean presented
FPS; it is correlation evidence, not attribution to Intel's solution flags. For
an x2 report at 33 FPS, reproduce a stable 32–35 FPS band after the 60-second
helper warm-up, first without Special K and then with it, and include the full
diagnostic generated from the same boot.

Pending file operations are exported only as privacy-safe component classes.
The collector recognizes the recurrent Microsoft Gaming Services proxy cleanup
only when every pending operation matches the exact System32 artifact pattern,
the pending copy and active DLL are byte-identical, and both have valid
Microsoft signatures. If this is the only restart marker it is informational,
not an actionable restart warning. An unverified candidate, another pending
file operation, Windows Update or Component Based Servicing still produces the
normal warning. Source and destination paths are never placed in the report.

It explicitly records that collection was read-only and offline, that no network
access occurred, that no personal files were inspected and that no general
software inventory was collected.

## Diagnostic ID and aliases

The Diagnostic ID is a random case key such as
`CLAWLAB-20260823-153012-A1B2C3`. It helps match a ZIP, GitHub issue and follow-up
without using a real identity. The optional case label is chosen by the user for
local organization.

The anonymized computer label follows `CLAW_<MODEL>_1`; it is separate from the
Diagnostic ID and case label.

## Reading the result

The first lines of `ClawLab-Support-Summary.txt` contain the Diagnostic ID,
machine alias, eligibility and consistency state. The complete decision evidence
is in `ClawLab-Consistency-Analysis.json`. Technical property names stay in
English so two reports remain comparable regardless of UI language.

If the result is `PARTIAL_DIAGNOSTIC`, inspect each section's `Error` property.
If it is `PRIVACY_VALIDATION_FAILED`, do not share the folder; collect a new
report after correcting the reported privacy finding.

## Support submission

Attach only the generated privacy-validated ZIP. Include the Diagnostic ID in
the issue title or form. Do not add raw registry exports, answer files, EDID
binary dumps, screenshots containing account data or unrelated logs unless a
maintainer explicitly requests a narrowly scoped, privacy-reviewed item.
