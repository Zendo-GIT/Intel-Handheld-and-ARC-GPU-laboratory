[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$SignedBundlePath,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string]$Version,
    [Parameter(Mandatory = $true)][string]$ExpectedSigner,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-fA-F0-9]{40}$')]
    [string]$ExpectedThumbprint,
    [string]$OutputDirectory = ''
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'SigningTools.ps1')

$kitRoot = Split-Path $PSScriptRoot -Parent
$packageName = 'MSI-Claw-Intel-VRR-Range-Fix'
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $kitRoot 'out\test-verification'
}
$outputFull = [IO.Path]::GetFullPath($OutputDirectory)
[IO.Directory]::CreateDirectory($outputFull) | Out-Null

$signedBundleFull = [IO.Path]::GetFullPath($SignedBundlePath)
if (-not (Test-Path -LiteralPath $signedBundleFull -PathType Leaf)) {
    throw "The test-signed SignPath bundle is missing: $signedBundleFull"
}

$temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'ClawLab-SignPath-Test-Verify-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($temporaryRoot) | Out-Null
try {
    $expandedRoot = Join-Path $temporaryRoot 'expanded'
    Expand-ClawLabSafeZip -ArchivePath $signedBundleFull -DestinationDirectory $expandedRoot
    $packageRoot = Join-Path $expandedRoot $packageName
    if (-not (Test-Path -LiteralPath $packageRoot -PathType Container)) {
        throw "The test-signed bundle does not contain the expected root: $packageName"
    }
    $unexpectedRootItems = @(Get-ChildItem -LiteralPath $expandedRoot -Force | Where-Object {
            -not $_.FullName.Equals($packageRoot, [StringComparison]::OrdinalIgnoreCase)
        })
    if ($unexpectedRootItems.Count -gt 0) {
        throw 'The test-signed bundle contains unexpected root entries.'
    }
    if (Test-Path -LiteralPath (Join-Path $packageRoot 'FILES_SHA256.txt')) {
        throw 'A test-signed input must not masquerade as a finalized production release.'
    }

    $expectedHelperPath = Join-Path $packageRoot 'scripts\ClawLab-Cursor-Refresh-Helper.exe'
    $allExecutables = @(Get-ChildItem -LiteralPath $packageRoot -Recurse -File | Where-Object {
            $_.Extension.ToLowerInvariant() -in @('.exe', '.dll', '.sys', '.com', '.scr')
        })
    if ($allExecutables.Count -ne 1 -or
        -not $allExecutables[0].FullName.Equals(
            $expectedHelperPath, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The test-signed bundle contains an unexpected executable payload.'
    }
    $helperVersion = [Reflection.AssemblyName]::GetAssemblyName($expectedHelperPath).Version.ToString()
    if ($helperVersion -cne "$Version.0") {
        throw "Test-signed helper version mismatch: $helperVersion"
    }

    $signableFiles = @(Get-ClawLabRuntimeSignableFiles -PackageRoot $packageRoot)
    $powerShellCount = @($signableFiles | Where-Object Extension -eq '.ps1').Count
    $vbsCount = @($signableFiles | Where-Object Extension -eq '.vbs').Count
    $exeCount = @($signableFiles | Where-Object Extension -eq '.exe').Count
    if ($powerShellCount -ne 18 -or $vbsCount -ne 3 -or $exeCount -ne 1) {
        throw "Unexpected test-signing scope: PS1=$powerShellCount VBS=$vbsCount EXE=$exeCount"
    }
    $signatureResults = @(Test-ClawLabAuthenticodeFiles -Files $signableFiles `
            -ExpectedSigner $ExpectedSigner `
            -ExpectedThumbprint $ExpectedThumbprint `
            -RequireTimestamp `
            -AllowUntrustedTestCertificate)

    $reportPath = Join-Path $outputFull 'TEST_SIGNATURE_VERIFICATION.json'
    $report = [ordered]@{
        SchemaVersion = 1
        Classification = 'TEST_CERTIFICATE_NOT_FOR_DISTRIBUTION'
        Project = 'ClawLab MSI Claw Intel VRR Range Fix'
        Version = $Version
        Bundle = [IO.Path]::GetFileName($signedBundleFull)
        BundleSha256 = (Get-FileHash -LiteralPath $signedBundleFull -Algorithm SHA256).Hash
        ExpectedSigner = $ExpectedSigner
        ExpectedThumbprint = $ExpectedThumbprint.ToUpperInvariant()
        AuthenticodeFiles = $signatureResults
        ProductionReleaseCreated = $false
    }
    [IO.File]::WriteAllText(
        $reportPath,
        ($report | ConvertTo-Json -Depth 8),
        [Text.UTF8Encoding]::new($false)
    )

    [pscustomobject]@{
        Result = 'PASS'
        Classification = 'TEST_CERTIFICATE_NOT_FOR_DISTRIBUTION'
        Version = $Version
        AuthenticodeFiles = $signatureResults.Count
        SignatureReport = $reportPath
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
