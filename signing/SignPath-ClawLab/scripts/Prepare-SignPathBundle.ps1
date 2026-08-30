[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string]$Version,
    [string]$OutputDirectory = ''
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'SigningTools.ps1')

$kitRoot = Split-Path $PSScriptRoot -Parent
$repositoryRoot = [IO.Path]::GetFullPath((Join-Path $kitRoot '..\..'))
$projectRoot = Join-Path $repositoryRoot 'utilities\msi-claw-8-intel-vrr-range-fix'
$builderPath = Join-Path $projectRoot 'tools\Build-Release.ps1'
$packageName = 'MSI-Claw-Intel-VRR-Range-Fix'
$bundleName = 'ClawLab-VRR-Signing-Bundle.zip'

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $kitRoot 'out\unsigned'
}
$outputFull = [IO.Path]::GetFullPath($OutputDirectory)
[IO.Directory]::CreateDirectory($outputFull) | Out-Null

if ([string]::IsNullOrWhiteSpace($env:CLAWLAB_ROSLYN_CSC)) {
    throw 'CLAWLAB_ROSLYN_CSC is not configured. Run Install-PinnedRoslyn.ps1 first.'
}

$temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'ClawLab-SignPath-Prepare-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($temporaryRoot) | Out-Null
try {
    $buildOutput = Join-Path $temporaryRoot 'build'
    $release = & $builderPath -Version $Version -OutputDirectory $buildOutput `
        -RequireDeterministicBuild
    if ([string]$release.Result -ne 'PASS' -or
        -not [bool]$release.DeterministicArchive -or
        -not [bool]$release.DeterministicHelper) {
        throw 'The unsigned release did not satisfy deterministic build requirements.'
    }

    $expandedRoot = Join-Path $temporaryRoot 'expanded'
    Expand-ClawLabSafeZip -ArchivePath ([string]$release.Archive) `
        -DestinationDirectory $expandedRoot
    $packageRoot = Join-Path $expandedRoot $packageName
    if (-not (Test-Path -LiteralPath $packageRoot -PathType Container)) {
        throw "The release ZIP does not contain the expected root: $packageName"
    }
    $unexpectedRootItems = @(Get-ChildItem -LiteralPath $expandedRoot -Force | Where-Object {
            -not $_.FullName.Equals($packageRoot, [StringComparison]::OrdinalIgnoreCase)
        })
    if ($unexpectedRootItems.Count -gt 0) {
        throw 'The release ZIP contains unexpected root entries.'
    }

    $manifestPath = Join-Path $packageRoot 'FILES_SHA256.txt'
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw 'The unsigned release manifest is missing before signing preparation.'
    }
    [IO.File]::Delete($manifestPath)

    $signableFiles = @(Get-ClawLabRuntimeSignableFiles -PackageRoot $packageRoot)
    $powerShellCount = @($signableFiles | Where-Object Extension -eq '.ps1').Count
    $vbsCount = @($signableFiles | Where-Object Extension -eq '.vbs').Count
    $exeCount = @($signableFiles | Where-Object Extension -eq '.exe').Count
    if ($powerShellCount -ne 18 -or $vbsCount -ne 3 -or $exeCount -ne 1) {
        throw "Unexpected signing scope: PS1=$powerShellCount VBS=$vbsCount EXE=$exeCount"
    }
    foreach ($file in $signableFiles) {
        $signature = Get-AuthenticodeSignature -LiteralPath $file.FullName
        if ([string]$signature.Status -ne 'NotSigned') {
            throw "The trusted build input must be unsigned: $($file.Name) [$($signature.Status)]"
        }
    }

    $bundlePath = Join-Path $outputFull $bundleName
    $reproPath = Join-Path $temporaryRoot 'repro-check.zip'
    New-ClawLabDeterministicZip -SourceDirectory $expandedRoot -DestinationPath $bundlePath
    New-ClawLabDeterministicZip -SourceDirectory $expandedRoot -DestinationPath $reproPath
    $bundleHash = (Get-FileHash -LiteralPath $bundlePath -Algorithm SHA256).Hash
    $reproHash = (Get-FileHash -LiteralPath $reproPath -Algorithm SHA256).Hash
    if ($bundleHash -cne $reproHash) {
        throw 'The SignPath input bundle is not deterministic.'
    }

    $hashPath = "$bundlePath.sha256.txt"
    [IO.File]::WriteAllText(
        $hashPath,
        "$($bundleHash.ToLowerInvariant()) *$bundleName`r`n",
        [Text.Encoding]::ASCII
    )
    $metadataPath = Join-Path $outputFull 'SIGNING_REQUEST.json'
    $metadata = [ordered]@{
        SchemaVersion = 1
        Project = 'ClawLab MSI Claw Intel VRR Range Fix'
        Version = $Version
        Bundle = $bundleName
        BundleSha256 = $bundleHash
        DeterministicHelper = $true
        DeterministicArchive = $true
        PowerShellFilesToSign = $powerShellCount
        WindowsScriptFilesToSign = $vbsCount
        PeFilesToSign = $exeCount
        FinalManifestPresent = $false
        FinalManifestStage = 'AFTER_AUTHENTICODE_SIGNING'
    }
    [IO.File]::WriteAllText(
        $metadataPath,
        ($metadata | ConvertTo-Json -Depth 4),
        [Text.UTF8Encoding]::new($false)
    )

    [pscustomobject]@{
        Result = 'PASS'
        Version = $Version
        Bundle = $bundlePath
        BundleSha256 = $bundleHash
        Metadata = $metadataPath
        SignableFiles = $signableFiles.Count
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
