# SignPath onboarding checklist

## Before applying

- [ ] Signing kit and policies are committed and public.
- [ ] `CODE_SIGNING_POLICY.md` is linked from the repository home page.
- [ ] The 3.0.0 GitHub Release remains unchanged and is described as unsigned.
- [ ] MIT license and complete public source are visible.
- [ ] Utility description, safety, privacy and recovery pages are public.
- [ ] GitHub MFA is enabled for every maintainer.
- [ ] No personal name, contact address, token, PFX or password is committed.
- [ ] The application text has been reviewed for accuracy.

## After acceptance

- [ ] SignPath MFA is enabled and recovery codes are stored offline.
- [ ] GitHub.com trusted build system is linked to the SignPath project.
- [ ] SignPath GitHub App access is limited to the intended repository.
- [ ] Project slug is recorded in GitHub variables.
- [ ] Artifact configuration `clawlab-vrr-release` is imported and accepted.
- [ ] Test and release signing-policy slugs are recorded.
- [ ] Test certificate Common Name and 40-hex SHA-1 thumbprint are recorded in
      the two exact GitHub variables.
- [ ] Release policy uses origin verification and manual approval.
- [ ] Submit-only API token is stored as `SIGNPATH_API_TOKEN`.
- [ ] No obsolete extended-verification token was created.
- [ ] `SIGNPATH_ENABLED=true` only after every previous item is complete.
- [ ] `CLAWLAB_PUBLISH_SIGNED_RELEASE=false` during onboarding.

## Test signing

- [ ] Run workflow **ClawLab VRR signed release** manually with the exact source
      version (`3.0.0` for the current onboarding-only test).
- [ ] Confirm the workflow used the test policy.
- [ ] Confirm unsigned bundle scope is exactly 22 files.
- [ ] Review/approve the test request in SignPath if required.
- [ ] Confirm all 22 signatures match the pinned test certificate and have an
      Authenticode timestamp; an untrusted self-signed chain is expected here.
- [ ] Confirm the result is labelled
      `TEST_CERTIFICATE_NOT_FOR_DISTRIBUTION` and no final release ZIP or
      GitHub attestation is created.
- [ ] Download the signed Actions artifact to a clean folder.
- [ ] Run `Verify-SignPathTestBundle.ps1` again on the downloaded test bundle.
- [ ] Do not publish the test-signed package as a production release.

## Ready for production

- [ ] Branch and tag rulesets are active.
- [ ] Full repository validation passes at the exact release commit.
- [ ] Version and release notes are final.
- [ ] A real-hardware release smoke test passes.
- [ ] The production tag is immutable and reachable from `master`.
- [ ] The SignPath request origin, commit, tag, version and file counts match.
- [ ] The signed ZIP is verified before upload.
- [ ] Public download is verified again after upload.
