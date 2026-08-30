[CmdletBinding()]
param(
    [string]$DestinationDirectory = ''
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'SigningTools.ps1')

$packageId = 'microsoft.net.compilers.toolset.framework'
$packageVersion = '4.14.0'
$packageSha256 = '070912A960C1533E6885A791FD5C8A6497BACFDE6F6B75C12A2D11AFCCB81249'
$packageUrl = "https://api.nuget.org/v3-flatcontainer/$packageId/$packageVersion/$packageId.$packageVersion.nupkg"

if ([string]::IsNullOrWhiteSpace($DestinationDirectory)) {
    $base = if (-not [string]::IsNullOrWhiteSpace($env:RUNNER_TEMP)) {
        $env:RUNNER_TEMP
    }
    else { [IO.Path]::GetTempPath() }
    $DestinationDirectory = Join-Path $base "ClawLab-Roslyn-$packageVersion"
}

$destinationFull = [IO.Path]::GetFullPath($DestinationDirectory)
$compilerPath = Join-Path $destinationFull 'tasks\net472\csc.exe'
$markerPath = Join-Path $destinationFull 'CLAWLAB_PACKAGE_SHA256.txt'
$reuse = (Test-Path -LiteralPath $compilerPath -PathType Leaf) -and
    (Test-Path -LiteralPath $markerPath -PathType Leaf) -and
    ([IO.File]::ReadAllText($markerPath, [Text.Encoding]::ASCII).Trim() -ceq $packageSha256)

if (-not $reuse) {
    $temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) (
        'ClawLab-Roslyn-Download-' + [Guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($temporaryRoot) | Out-Null
    try {
        $packagePath = Join-Path $temporaryRoot "$packageId.$packageVersion.nupkg"
        [Net.ServicePointManager]::SecurityProtocol =
            [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $packageUrl -OutFile $packagePath -UseBasicParsing
        $actualPackageHash = (Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash
        if ($actualPackageHash -cne $packageSha256) {
            throw "Pinned Roslyn package hash mismatch: $actualPackageHash"
        }

        $expandedRoot = Join-Path $temporaryRoot 'expanded'
        Expand-ClawLabSafeZip -ArchivePath $packagePath -DestinationDirectory $expandedRoot
        $expandedCompiler = Join-Path $expandedRoot 'tasks\net472\csc.exe'
        if (-not (Test-Path -LiteralPath $expandedCompiler -PathType Leaf)) {
            throw 'The pinned Roslyn package does not contain tasks\net472\csc.exe.'
        }
        $compilerSignature = Get-AuthenticodeSignature -LiteralPath $expandedCompiler
        $compilerSubject = if ($null -ne $compilerSignature.SignerCertificate) {
            [string]$compilerSignature.SignerCertificate.Subject
        }
        else { '' }
        if ([string]$compilerSignature.Status -ne 'Valid' -or
            $compilerSubject.IndexOf('Microsoft Corporation', [StringComparison]::OrdinalIgnoreCase) -lt 0) {
            throw "The pinned Roslyn compiler is not validly signed by Microsoft: $compilerSubject"
        }

        if (Test-Path -LiteralPath $destinationFull -PathType Container) {
            [IO.Directory]::Delete($destinationFull, $true)
        }
        [IO.Directory]::Move($expandedRoot, $destinationFull)
        [IO.File]::WriteAllText($markerPath, $packageSha256 + "`r`n", [Text.Encoding]::ASCII)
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
}

$finalSignature = Get-AuthenticodeSignature -LiteralPath $compilerPath
if ([string]$finalSignature.Status -ne 'Valid') {
    throw 'The installed pinned Roslyn compiler signature is not valid.'
}

$env:CLAWLAB_ROSLYN_CSC = $compilerPath
if (-not [string]::IsNullOrWhiteSpace($env:GITHUB_ENV)) {
    [IO.File]::AppendAllText(
        $env:GITHUB_ENV,
        "CLAWLAB_ROSLYN_CSC=$compilerPath`n",
        [Text.UTF8Encoding]::new($false)
    )
}
if (-not [string]::IsNullOrWhiteSpace($env:GITHUB_OUTPUT)) {
    [IO.File]::AppendAllText(
        $env:GITHUB_OUTPUT,
        "csc_path=$compilerPath`n",
        [Text.UTF8Encoding]::new($false)
    )
}

[pscustomobject]@{
    Result = 'PASS'
    Package = "Microsoft.Net.Compilers.Toolset.Framework $packageVersion"
    PackageSha256 = $packageSha256
    Compiler = $compilerPath
    CompilerSigner = [string]$finalSignature.SignerCertificate.Subject
    Reused = $reuse
}
