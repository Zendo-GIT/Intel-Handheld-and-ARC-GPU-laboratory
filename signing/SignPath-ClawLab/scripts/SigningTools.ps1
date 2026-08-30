Set-StrictMode -Version 2.0

function New-ClawLabDeterministicZip {
    param(
        [Parameter(Mandatory = $true)][string]$SourceDirectory,
        [Parameter(Mandatory = $true)][string]$DestinationPath
    )

    Add-Type -AssemblyName System.IO.Compression
    $sourceFull = [IO.Path]::GetFullPath($SourceDirectory).TrimEnd('\')
    $destinationFull = [IO.Path]::GetFullPath($DestinationPath)
    if (-not (Test-Path -LiteralPath $sourceFull -PathType Container)) {
        throw "ZIP source directory is missing: $sourceFull"
    }
    if ($destinationFull.StartsWith(
            $sourceFull + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The ZIP destination cannot be inside its source directory.'
    }
    [IO.Directory]::CreateDirectory((Split-Path $destinationFull -Parent)) | Out-Null
    if (Test-Path -LiteralPath $destinationFull -PathType Leaf) {
        [IO.File]::Delete($destinationFull)
    }

    $relativePaths = [string[]]@(
        Get-ChildItem -LiteralPath $sourceFull -Recurse -File | ForEach-Object {
            $_.FullName.Substring($sourceFull.Length + 1)
        }
    )
    [Array]::Sort($relativePaths, [StringComparer]::Ordinal)

    $fileStream = [IO.File]::Open(
        $destinationFull,
        [IO.FileMode]::CreateNew,
        [IO.FileAccess]::Write,
        [IO.FileShare]::None
    )
    $archive = $null
    try {
        $archive = [IO.Compression.ZipArchive]::new(
            $fileStream, [IO.Compression.ZipArchiveMode]::Create, $false)
        $fixedTimestamp = [DateTimeOffset]::new(
            1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
        foreach ($relativePath in $relativePaths) {
            $entryName = $relativePath.Replace('\', '/')
            $entry = $archive.CreateEntry(
                $entryName, [IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = $fixedTimestamp
            $inputStream = [IO.File]::OpenRead((Join-Path $sourceFull $relativePath))
            $outputStream = $null
            try {
                $outputStream = $entry.Open()
                $inputStream.CopyTo($outputStream)
            }
            finally {
                if ($null -ne $outputStream) { $outputStream.Dispose() }
                $inputStream.Dispose()
            }
        }
    }
    finally {
        if ($null -ne $archive) { $archive.Dispose() }
        $fileStream.Dispose()
    }
}

function Expand-ClawLabSafeZip {
    param(
        [Parameter(Mandatory = $true)][string]$ArchivePath,
        [Parameter(Mandatory = $true)][string]$DestinationDirectory
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archiveFull = [IO.Path]::GetFullPath($ArchivePath)
    $destinationFull = [IO.Path]::GetFullPath($DestinationDirectory).TrimEnd('\')
    if (-not (Test-Path -LiteralPath $archiveFull -PathType Leaf)) {
        throw "ZIP archive is missing: $archiveFull"
    }
    [IO.Directory]::CreateDirectory($destinationFull) | Out-Null
    $seen = [Collections.Generic.HashSet[string]]::new(
        [StringComparer]::OrdinalIgnoreCase)
    $zip = [IO.Compression.ZipFile]::OpenRead($archiveFull)
    try {
        if ($zip.Entries.Count -eq 0) { throw 'The ZIP archive is empty.' }
        foreach ($entry in $zip.Entries) {
            $entryName = [string]$entry.FullName
            if ([string]::IsNullOrWhiteSpace($entryName) -or
                [IO.Path]::IsPathRooted($entryName) -or
                $entryName.Contains(':')) {
                throw "Unsafe ZIP entry: $entryName"
            }
            $components = @($entryName.Replace('\', '/').Split('/') |
                Where-Object { $_ -ne '' })
            if ($components -contains '..') {
                throw "ZIP traversal entry rejected: $entryName"
            }
            $relativePath = $entryName.Replace('/', '\')
            $targetPath = [IO.Path]::GetFullPath((Join-Path $destinationFull $relativePath))
            if (-not $targetPath.StartsWith(
                    $destinationFull + [IO.Path]::DirectorySeparatorChar,
                    [StringComparison]::OrdinalIgnoreCase)) {
                throw "ZIP entry escapes the destination: $entryName"
            }
            if (-not $seen.Add($targetPath)) {
                throw "Duplicate ZIP entry rejected: $entryName"
            }
            if ([string]::IsNullOrEmpty($entry.Name)) {
                [IO.Directory]::CreateDirectory($targetPath) | Out-Null
                continue
            }
            [IO.Directory]::CreateDirectory((Split-Path $targetPath -Parent)) | Out-Null
            $inputStream = $entry.Open()
            $outputStream = [IO.File]::Open(
                $targetPath,
                [IO.FileMode]::CreateNew,
                [IO.FileAccess]::Write,
                [IO.FileShare]::None
            )
            try { $inputStream.CopyTo($outputStream) }
            finally {
                $outputStream.Dispose()
                $inputStream.Dispose()
            }
        }
    }
    finally { $zip.Dispose() }
}

function Write-ClawLabFileManifest {
    param([Parameter(Mandatory = $true)][string]$PackageRoot)

    $rootFull = [IO.Path]::GetFullPath($PackageRoot).TrimEnd('\')
    $manifestPath = Join-Path $rootFull 'FILES_SHA256.txt'
    if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
        [IO.File]::Delete($manifestPath)
    }
    $items = @(Get-ChildItem -LiteralPath $rootFull -Recurse -File | ForEach-Object {
            [pscustomobject]@{
                RelativePath = $_.FullName.Substring($rootFull.Length + 1).Replace('\', '/')
                FullName = $_.FullName
            }
        })
    $relativePaths = [string[]]@($items | ForEach-Object RelativePath)
    [Array]::Sort($relativePaths, [StringComparer]::Ordinal)
    $byPath = @{}
    foreach ($item in $items) { $byPath[[string]$item.RelativePath] = [string]$item.FullName }
    $lines = foreach ($relativePath in $relativePaths) {
        $hash = (Get-FileHash -LiteralPath $byPath[$relativePath] -Algorithm SHA256).Hash.ToLowerInvariant()
        "$hash *$relativePath"
    }
    [IO.File]::WriteAllLines($manifestPath, [string[]]$lines, [Text.Encoding]::ASCII)
    return [pscustomobject]@{ Path = $manifestPath; Entries = @($lines).Count }
}

function Test-ClawLabFileManifest {
    param([Parameter(Mandatory = $true)][string]$PackageRoot)

    $rootFull = [IO.Path]::GetFullPath($PackageRoot).TrimEnd('\')
    $manifestPath = Join-Path $rootFull 'FILES_SHA256.txt'
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw 'FILES_SHA256.txt is missing.'
    }
    $seen = [Collections.Generic.HashSet[string]]::new(
        [StringComparer]::OrdinalIgnoreCase)
    $lines = @([IO.File]::ReadAllLines($manifestPath, [Text.Encoding]::ASCII))
    foreach ($line in $lines) {
        $match = [regex]::Match($line, '^([a-f0-9]{64}) \*(.+)$')
        if (-not $match.Success) { throw "Invalid manifest line: $line" }
        $relativePath = $match.Groups[2].Value
        if (-not $seen.Add($relativePath)) { throw "Duplicate manifest path: $relativePath" }
        $fullPath = [IO.Path]::GetFullPath((Join-Path $rootFull $relativePath))
        if (-not $fullPath.StartsWith(
                $rootFull + [IO.Path]::DirectorySeparatorChar,
                [StringComparison]::OrdinalIgnoreCase) -or
            -not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
            throw "Unsafe or missing manifest path: $relativePath"
        }
        $actual = (Get-FileHash -LiteralPath $fullPath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -cne $match.Groups[1].Value) {
            throw "Manifest hash mismatch: $relativePath"
        }
    }
    $fileCount = @(Get-ChildItem -LiteralPath $rootFull -Recurse -File).Count
    if ($fileCount -ne $lines.Count + 1) {
        throw "Manifest coverage mismatch: $($lines.Count) entries for $fileCount files."
    }
    return [pscustomobject]@{ Result = 'PASS'; Entries = $lines.Count }
}

function Get-ClawLabRuntimeSignableFiles {
    param([Parameter(Mandatory = $true)][string]$PackageRoot)

    $scriptsRoot = Join-Path ([IO.Path]::GetFullPath($PackageRoot)) 'scripts'
    if (-not (Test-Path -LiteralPath $scriptsRoot -PathType Container)) {
        throw 'The packaged runtime scripts directory is missing.'
    }
    $allSignables = @(Get-ChildItem -LiteralPath $scriptsRoot -Recurse -File | Where-Object {
            $_.Extension.ToLowerInvariant() -in @('.exe', '.ps1', '.vbs')
        })
    $nestedSignables = @($allSignables | Where-Object {
            -not $_.DirectoryName.Equals($scriptsRoot, [StringComparison]::OrdinalIgnoreCase)
        })
    if ($nestedSignables.Count -gt 0) {
        throw "Nested runtime signable files are not allowed:`n$($nestedSignables.FullName -join "`n")"
    }
    return @($allSignables | Sort-Object Name)
}

function Test-ClawLabAuthenticodeFiles {
    param(
        [Parameter(Mandatory = $true)][IO.FileInfo[]]$Files,
        [Parameter(Mandatory = $true)][string]$ExpectedSigner,
        [string]$ExpectedThumbprint = '',
        [switch]$RequireTimestamp,
        [switch]$AllowUntrustedTestCertificate
    )

    $normalizedExpectedThumbprint = $ExpectedThumbprint.Replace(' ', '').ToUpperInvariant()
    if (-not [string]::IsNullOrWhiteSpace($normalizedExpectedThumbprint) -and
        -not [regex]::IsMatch($normalizedExpectedThumbprint, '^[A-F0-9]{40}$')) {
        throw 'ExpectedThumbprint must be a complete 40-character SHA-1 certificate thumbprint.'
    }
    $results = foreach ($file in $Files) {
        $signature = Get-AuthenticodeSignature -LiteralPath $file.FullName
        $status = [string]$signature.Status
        $subject = if ($null -ne $signature.SignerCertificate) {
            [string]$signature.SignerCertificate.Subject
        }
        else { '' }
        $simpleName = if ($null -ne $signature.SignerCertificate) {
            [string]$signature.SignerCertificate.GetNameInfo(
                [Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false)
        }
        else { '' }
        $allowedStatus = $status -ceq 'Valid' -or
            ($AllowUntrustedTestCertificate -and $status -ceq 'UnknownError')
        if (-not $allowedStatus) {
            throw "Authenticode signature is not valid for this policy: $($file.Name) [$status]"
        }
        if (-not $simpleName.Equals($ExpectedSigner, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Unexpected Authenticode signer for $($file.Name): $simpleName [$subject]"
        }
        $actualThumbprint = if ($null -ne $signature.SignerCertificate) {
            ([string]$signature.SignerCertificate.Thumbprint).Replace(' ', '').ToUpperInvariant()
        }
        else { '' }
        if (-not [string]::IsNullOrWhiteSpace($normalizedExpectedThumbprint) -and
            $actualThumbprint -cne $normalizedExpectedThumbprint) {
            throw "Unexpected Authenticode certificate thumbprint for $($file.Name): $actualThumbprint"
        }
        if ($RequireTimestamp -and $null -eq $signature.TimeStamperCertificate) {
            throw "Authenticode timestamp is missing: $($file.Name)"
        }
        [pscustomobject]@{
            File = $file.Name
            Status = $status
            SignerSimpleName = $simpleName
            SignerSubject = $subject
            SignerThumbprint = $actualThumbprint
            TimestampSubject = if ($null -ne $signature.TimeStamperCertificate) {
                [string]$signature.TimeStamperCertificate.Subject
            }
            else { $null }
        }
    }
    return @($results)
}
