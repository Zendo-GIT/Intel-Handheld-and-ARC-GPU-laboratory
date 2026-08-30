# Security policy

## Reporting a vulnerability

Use GitHub private security advisories for a flaw that could:

- modify an unintended file or path;
- accept an unknown executable build;
- fail to restore a verified vanilla file;
- return network access while a protected executable remains modified;
- expose private local data;
- package a prohibited binary or archive.

Ordinary compatibility and installation bugs may use the game-specific issue form.

Do not attach proprietary game files, executable backups, save data, account data, crash dumps, private ETL files, anti-cheat bypasses, or bypass links.

## Code-signing incidents

Treat a leaked SignPath API token, unauthorized signing request, unexpected
publisher, missing timestamp, altered signed asset, signing-workflow change or
GitHub account compromise as a private security issue. Disable signing, revoke
the affected token and preserve the tag, commit, artifact hashes, workflow URL
and SignPath request ID before investigating.

The repository never stores a signing private key, PFX or certificate password.
See the [Code signing policy](CODE_SIGNING_POLICY.md) for the exact trust
boundary, verification procedure and incident response.

## Anti-cheat boundary

The repository does not accept requests to evade anti-cheat detection, enable online use of a modified protected executable, or distribute a bypass. The Inazuma project is offline-only and its fail-closed network/restoration behavior is considered security-sensitive.
