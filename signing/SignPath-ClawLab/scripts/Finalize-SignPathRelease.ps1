[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$SignedBundlePath,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string]$Version,
    [string]$ExpectedSigner = 'SignPath Foundation',
    [string]$OutputDirectory = ''
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'SigningTools.ps1')

$kitRoot = Split-Path $PSScriptRoot -Parent
$packageName = 'MSI-Claw-Intel-VRR-Range-Fix'
$releaseName = "$packageName-$Version.zip"
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $kitRoot 'out\final'
}
$outputFull = [IO.Path]::GetFullPath($OutputDirectory)
[IO.Directory]::CreateDirectory($outputFull) | Out-Null

$signedBundleFull = [IO.Path]::GetFullPath($SignedBundlePath)
if (-not (Test-Path -LiteralPath $signedBundleFull -PathType Leaf)) {
    throw "The signed SignPath bundle is missing: $signedBundleFull"
}

$temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'ClawLab-SignPath-Finalize-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($temporaryRoot) | Out-Null
try {
    $expandedRoot = Join-Path $temporaryRoot 'expanded'
    Expand-ClawLabSafeZip -ArchivePath $signedBundleFull -DestinationDirectory $expandedRoot
    $packageRoot = Join-Path $expandedRoot $packageName
    if (-not (Test-Path -LiteralPath $packageRoot -PathType Container)) {
        throw "The signed bundle does not contain the expected root: $packageName"
    }
    $unexpectedRootItems = @(Get-ChildItem -LiteralPath $expandedRoot -Force | Where-Object {
            -not $_.FullName.Equals($packageRoot, [StringComparison]::OrdinalIgnoreCase)
        })
    if ($unexpectedRootItems.Count -gt 0) {
        throw 'The signed bundle contains unexpected root entries.'
    }
    if (Test-Path -LiteralPath (Join-Path $packageRoot 'FILES_SHA256.txt')) {
        throw 'The signed input unexpectedly contains a pre-signing manifest.'
    }

    $allExecutables = @(Get-ChildItem -LiteralPath $packageRoot -Recurse -File | Where-Object {
            $_.Extension.ToLowerInvariant() -in @('.exe', '.dll', '.sys', '.com', '.scr')
        })
    $expectedHelperPath = Join-Path $packageRoot 'scripts\ClawLab-Cursor-Refresh-Helper.exe'
    if ($allExecutables.Count -ne 1 -or
        -not $allExecutables[0].FullName.Equals(
            $expectedHelperPath, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The signed bundle contains an unexpected executable payload.'
    }

    $helperVersion = [Reflection.AssemblyName]::GetAssemblyName($expectedHelperPath).Version.ToString()
    if ($helperVersion -cne "$Version.0") {
        throw "Signed helper version mismatch: $helperVersion"
    }

    $signableFiles = @(Get-ClawLabRuntimeSignableFiles -PackageRoot $packageRoot)
    $powerShellCount = @($signableFiles | Where-Object Extension -eq '.ps1').Count
    $vbsCount = @($signableFiles | Where-Object Extension -eq '.vbs').Count
    $exeCount = @($signableFiles | Where-Object Extension -eq '.exe').Count
    if ($powerShellCount -ne 18 -or $vbsCount -ne 3 -or $exeCount -ne 1) {
        throw "Unexpected signed scope: PS1=$powerShellCount VBS=$vbsCount EXE=$exeCount"
    }
    $signatureResults = @(Test-ClawLabAuthenticodeFiles -Files $signableFiles `
            -ExpectedSigner $ExpectedSigner -RequireTimestamp)

    $manifest = Write-ClawLabFileManifest -PackageRoot $packageRoot
    $manifestCheck = Test-ClawLabFileManifest -PackageRoot $packageRoot
    if ([string]$manifestCheck.Result -ne 'PASS') {
        throw 'The final signed package manifest did not verify.'
    }

    $releasePath = Join-Path $outputFull $releaseName
    $reproPath = Join-Path $temporaryRoot 'repro-check.zip'
    New-ClawLabDeterministicZip -SourceDirectory $expandedRoot -DestinationPath $releasePath
    New-ClawLabDeterministicZip -SourceDirectory $expandedRoot -DestinationPath $reproPath
    $releaseHash = (Get-FileHash -LiteralPath $releasePath -Algorithm SHA256).Hash
    $reproHash = (Get-FileHash -LiteralPath $reproPath -Algorithm SHA256).Hash
    if ($releaseHash -cne $reproHash) {
        throw 'Final signed ZIP creation is not deterministic for identical signed input.'
    }

    $verificationRoot = Join-Path $temporaryRoot 'verification'
    Expand-ClawLabSafeZip -ArchivePath $releasePath -DestinationDirectory $verificationRoot
    $verifiedPackageRoot = Join-Path $verificationRoot $packageName
    [void](Test-ClawLabFileManifest -PackageRoot $verifiedPackageRoot)
    $verifiedSignables = @(Get-ClawLabRuntimeSignableFiles -PackageRoot $verifiedPackageRoot)
    [void](Test-ClawLabAuthenticodeFiles -Files $verifiedSignables `
            -ExpectedSigner $ExpectedSigner -RequireTimestamp)

    $hashPath = "$releasePath.sha256.txt"
    [IO.File]::WriteAllText(
        $hashPath,
        "$($releaseHash.ToLowerInvariant()) *$releaseName`r`n",
        [Text.Encoding]::ASCII
    )
    $reportPath = Join-Path $outputFull 'SIGNATURE_VERIFICATION.json'
    $relativeSignatureResults = @($signatureResults | ForEach-Object {
            [ordered]@{
                File = "scripts/$($_.File)"
                Status = $_.Status
                SignerSimpleName = $_.SignerSimpleName
                SignerSubject = $_.SignerSubject
                SignerThumbprint = $_.SignerThumbprint
                TimestampSubject = $_.TimestampSubject
            }
        })
    $report = [ordered]@{
        SchemaVersion = 1
        Project = 'ClawLab MSI Claw Intel VRR Range Fix'
        Version = $Version
        ExpectedSigner = $ExpectedSigner
        Release = $releaseName
        ReleaseSha256 = $releaseHash
        ManifestEntries = [int]$manifest.Entries
        AuthenticodeFiles = $relativeSignatureResults
        GitHubAttestation = 'CREATED_BY_WORKFLOW_AFTER_THIS_REPORT'
    }
    [IO.File]::WriteAllText(
        $reportPath,
        ($report | ConvertTo-Json -Depth 8),
        [Text.UTF8Encoding]::new($false)
    )

    [pscustomobject]@{
        Result = 'PASS'
        Version = $Version
        Release = $releasePath
        ReleaseSha256 = $releaseHash
        HashFile = $hashPath
        SignatureReport = $reportPath
        ManifestEntries = [int]$manifest.Entries
        AuthenticodeFiles = $signatureResults.Count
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
