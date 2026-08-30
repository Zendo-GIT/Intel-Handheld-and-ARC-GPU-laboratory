# ClawLab diagnostic privacy design

ClawLab diagnostics are local, offline and opt-in. The diagnostic has no
telemetry, server, account system or automatic upload. The user reviews the
folder and decides whether to create and share the ZIP manually.

## Collection model

The collector uses an explicit whitelist. It reads only the state needed to
understand installation, recovery and compatibility failures:

- non-unique MSI model family and Windows edition/build;
- selected PowerShell, UAC, WDAC, AppLocker, Device Guard, Defender and required
  service state;
- summarized ACLs for Windows roots and ClawLab package/state/runtime paths;
- Intel GPU/driver, internal-panel model and EDID hashes;
- ClawLab VRR/LFC/helper/task/recovery state;
- targeted evidence for known VRR, EDID and Windows-modification tools;
- answers explicitly entered in the support questionnaire.

The collector does not enumerate general installed software, browse personal
folders, read browser history, inspect documents, capture a screen, record
keystrokes or access the network.

## Data that is never exported

- passwords, passphrases, tokens, secrets and product keys;
- e-mail addresses, IP addresses, MAC addresses, SSIDs and BSSIDs;
- hardware serial numbers and raw PnP instance identities;
- real user name, computer name, domain, SID or unredacted user path;
- browser data, personal documents or a general application inventory;
- raw `autounattend.xml`, answer files, arbitrary registry exports, EDID bytes,
  pending-operation paths, dumps or traces.

Questionnaire text warns the user not to paste personal data. Sensitive
property names are excluded even if a future collector accidentally supplies
one.

## Anonymization process

1. A random local Diagnostic ID is created:
   `CLAWLAB-yyyyMMdd-HHmmss-RANDOMHEX`.
2. The PC name is replaced with `CLAW_<MODEL>_1`, for example
   `CLAW_A1M_1`, `CLAW_7_AI_PLUS_1`, `CLAW_8_AI_PLUS_1` or
   `CLAW_8_EX_AI_PLUS_1`.
3. The current user becomes `USER_1`; the current SID becomes
   `SID_CURRENT_USER`.
4. User-profile paths are replaced by `%USERPROFILE%`, `%LOCALAPPDATA%`,
   `%APPDATA%` or `%TEMP%`.
5. Other SIDs and GUIDs receive run-local, relationship-preserving aliases such
   as `SID_OTHER_1` and `GUID_1`.
6. E-mail, IPv4, IPv6, MAC and product-key patterns are removed.
7. Exact dotted values held by explicit application-version properties are
   normalized to unambiguous `VERSION_...` tokens. This preserves diagnostic
   version evidence without weakening IP filtering; real IP properties and IP
   patterns in ordinary text are still excluded or redacted.
8. Properties such as password, token, secret, product key, serial number,
   command line, raw XML and raw registry export are replaced with an explicit
   exclusion marker.
9. Pending file rename/delete values are reduced to action, artifact class and
   trust classification; their source and destination paths are discarded
   before the diagnostic object is exported.
10. Every generated text/JSON/manifest file is scanned again. If a raw identity
   or sensitive pattern remains, the result is
   `PRIVACY_VALIDATION_FAILED` and no ZIP is created.

Identity fields are anonymized using their property context. Global fallback
replacement uses complete-token boundaries and does not treat a three-character
OEM label such as `MSI` as a unique machine identity. This preserves stable
technical values such as `MSI_FACTORY_PREINSTALLED`, `MSI_CENTER` and
`MSI Center` while an actual `ComputerName` field still becomes the anonymous
`CLAW_<MODEL>_1` alias.

The numbering is scoped to one diagnostic. It is designed to preserve useful
relationships inside a report without creating a persistent cross-report user
identifier.

## Files and integrity

The local output contains:

- `ClawLab-Support-Summary.txt`;
- `ClawLab-Support-Questionnaire.json`;
- `ClawLab-Automated-Diagnostics.json`;
- `ClawLab-Consistency-Analysis.json`;
- `ClawLab-Privacy-Report.txt`;
- `ClawLab-Privacy-Validation.json`;
- `ClawLab-Diagnostic-Files.sha256.txt`.

The SHA-256 manifest lets the recipient verify that the files were not changed
after generation. ClawLab retains no remote copy because it performs no upload.
The user may delete the local folder and ZIP at any time.

## Scope and limitation

No automated redaction system can make arbitrary free-form text risk-free.
ClawLab therefore combines a warning, a whitelist, deterministic redaction, a
fail-closed final scan and a mandatory user preview. Users should still read
every generated file before sharing it.
