[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ReleasePath,
    [string]$ExpectedSigner = 'SignPath Foundation',
    [string]$ChecksumPath = '',
    [switch]$VerifyGitHubAttestation,
    [string]$GitHubRepository = 'Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory'
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'SigningTools.ps1')

$releaseFull = [IO.Path]::GetFullPath($ReleasePath)
if (-not (Test-Path -LiteralPath $releaseFull -PathType Leaf)) {
    throw "Release ZIP is missing: $releaseFull"
}
$actualHash = (Get-FileHash -LiteralPath $releaseFull -Algorithm SHA256).Hash.ToLowerInvariant()
if ([string]::IsNullOrWhiteSpace($ChecksumPath)) {
    $candidate = "$releaseFull.sha256.txt"
    if (Test-Path -LiteralPath $candidate -PathType Leaf) { $ChecksumPath = $candidate }
}
if (-not [string]::IsNullOrWhiteSpace($ChecksumPath)) {
    $checksumFull = [IO.Path]::GetFullPath($ChecksumPath)
    $checksumLine = [IO.File]::ReadAllText($checksumFull, [Text.Encoding]::ASCII).Trim()
    $checksumMatch = [regex]::Match($checksumLine, '^([a-f0-9]{64}) \*(.+)$')
    if (-not $checksumMatch.Success -or
        $checksumMatch.Groups[1].Value -cne $actualHash -or
        $checksumMatch.Groups[2].Value -cne [IO.Path]::GetFileName($releaseFull)) {
        throw 'The release checksum sidecar does not match the ZIP.'
    }
}

$temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'ClawLab-Signed-Release-Verify-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($temporaryRoot) | Out-Null
try {
    Expand-ClawLabSafeZip -ArchivePath $releaseFull -DestinationDirectory $temporaryRoot
    $packageRoot = Join-Path $temporaryRoot 'MSI-Claw-Intel-VRR-Range-Fix'
    if (-not (Test-Path -LiteralPath $packageRoot -PathType Container)) {
        throw 'The release does not contain the expected package root.'
    }
    $unexpectedRootItems = @(Get-ChildItem -LiteralPath $temporaryRoot -Force | Where-Object {
            -not $_.FullName.Equals($packageRoot, [StringComparison]::OrdinalIgnoreCase)
        })
    if ($unexpectedRootItems.Count -gt 0) {
        throw 'The release contains unexpected root entries.'
    }
    $manifest = Test-ClawLabFileManifest -PackageRoot $packageRoot
    $signableFiles = @(Get-ClawLabRuntimeSignableFiles -PackageRoot $packageRoot)
    $powerShellCount = @($signableFiles | Where-Object Extension -eq '.ps1').Count
    $vbsCount = @($signableFiles | Where-Object Extension -eq '.vbs').Count
    $exeCount = @($signableFiles | Where-Object Extension -eq '.exe').Count
    if ($powerShellCount -ne 18 -or $vbsCount -ne 3 -or $exeCount -ne 1) {
        throw "Unexpected signed release scope: PS1=$powerShellCount VBS=$vbsCount EXE=$exeCount"
    }
    $expectedHelperPath = Join-Path $packageRoot 'scripts\ClawLab-Cursor-Refresh-Helper.exe'
    $allExecutables = @(Get-ChildItem -LiteralPath $packageRoot -Recurse -File | Where-Object {
            $_.Extension.ToLowerInvariant() -in @('.exe', '.dll', '.sys', '.com', '.scr')
        })
    if ($allExecutables.Count -ne 1 -or
        -not $allExecutables[0].FullName.Equals(
            $expectedHelperPath, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The release contains an unexpected executable payload.'
    }
    $releaseNameMatch = [regex]::Match(
        [IO.Path]::GetFileName($releaseFull),
        '^MSI-Claw-Intel-VRR-Range-Fix-(\d+\.\d+\.\d+)\.zip$')
    if (-not $releaseNameMatch.Success) {
        throw 'The signed release filename does not contain a valid ClawLab version.'
    }
    $helperVersion = [Reflection.AssemblyName]::GetAssemblyName($expectedHelperPath).Version.ToString()
    if ($helperVersion -cne ($releaseNameMatch.Groups[1].Value + '.0')) {
        throw "Signed helper version does not match the release filename: $helperVersion"
    }
    $signatures = @(Test-ClawLabAuthenticodeFiles -Files $signableFiles `
            -ExpectedSigner $ExpectedSigner -RequireTimestamp)

    $attestation = 'NOT_REQUESTED'
    if ($VerifyGitHubAttestation) {
        $gh = Get-Command gh.exe -ErrorAction SilentlyContinue
        if ($null -eq $gh) { throw 'GitHub CLI is required for attestation verification.' }
        & $gh.Source attestation verify $releaseFull --repo $GitHubRepository | Out-Host
        if ($LASTEXITCODE -ne 0) { throw 'GitHub artifact attestation verification failed.' }
        $attestation = 'VALID'
    }

    [pscustomobject]@{
        Result = 'PASS'
        Release = $releaseFull
        ReleaseSha256 = $actualHash.ToUpperInvariant()
        ManifestEntries = [int]$manifest.Entries
        AuthenticodeFiles = $signatures.Count
        ExpectedSigner = $ExpectedSigner
        GitHubAttestation = $attestation
    }
}
finally {
    $temporaryFull = [IO.Path]::GetFullPath($temporaryRoot)
    $systemTemp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
    if ($temporaryFull.StartsWith(
            $systemTemp + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase) -and
        (Test-Path -LiteralPath $temporaryFull -PathType Container)) {
        [IO.Directory]::Delete($temporaryFull, $true)
    }
}
