[CmdletBinding()]
param(
    [switch]$IncludeBuild,
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string]$Version = '3.0.0'
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'SigningTools.ps1')

function Assert-ClawLabSigningCondition {
    param(
        [Parameter(Mandatory = $true)][bool]$Condition,
        [Parameter(Mandatory = $true)][string]$Message
    )
    if (-not $Condition) { throw $Message }
}

$kitRoot = Split-Path $PSScriptRoot -Parent
$repositoryRoot = [IO.Path]::GetFullPath((Join-Path $kitRoot '..\..'))
$workflowPath = Join-Path $repositoryRoot '.github\workflows\clawlab-vrr-signpath-release.yml'
$artifactConfigurationPath = Join-Path $repositoryRoot '.signpath\artifact-configurations\clawlab-vrr-release.xml'
$codeSigningPolicyPath = Join-Path $repositoryRoot 'CODE_SIGNING_POLICY.md'
$projectRoot = Join-Path $repositoryRoot 'utilities\msi-claw-8-intel-vrr-range-fix'

$requiredFiles = @(
    $workflowPath,
    $artifactConfigurationPath,
    $codeSigningPolicyPath,
    (Join-Path $repositoryRoot '.github\CODEOWNERS'),
    (Join-Path $kitRoot 'README.md'),
    (Join-Path $kitRoot 'TUTORIEL_COMPLET.md'),
    (Join-Path $kitRoot 'CANDIDATURE_SIGNPATH.md'),
    (Join-Path $kitRoot 'CONFIGURATION_GITHUB.md'),
    (Join-Path $kitRoot 'CHECKLIST.md'),
    (Join-Path $kitRoot 'RELEASE_CHECKLIST_TEMPLATE.md'),
    (Join-Path $kitRoot 'VALIDATION_REPORT.md'),
    (Join-Path $PSScriptRoot 'Install-PinnedRoslyn.ps1'),
    (Join-Path $PSScriptRoot 'Prepare-SignPathBundle.ps1'),
    (Join-Path $PSScriptRoot 'Verify-SignPathTestBundle.ps1'),
    (Join-Path $PSScriptRoot 'Finalize-SignPathRelease.ps1'),
    (Join-Path $PSScriptRoot 'Verify-SignedRelease.ps1')
)
foreach ($requiredFile in $requiredFiles) {
    Assert-ClawLabSigningCondition `
        -Condition (Test-Path -LiteralPath $requiredFile -PathType Leaf) `
        -Message "Required signing-kit file is missing: $requiredFile"
}

$powerShellFiles = @(Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.ps1')
foreach ($scriptFile in $powerShellFiles) {
    $tokens = $null
    $parseErrors = $null
    [void][Management.Automation.Language.Parser]::ParseFile(
        $scriptFile.FullName, [ref]$tokens, [ref]$parseErrors)
    if (@($parseErrors).Count -gt 0) {
        throw "PowerShell parse failure in $($scriptFile.Name): $((@($parseErrors | ForEach-Object Message)) -join ' | ')"
    }
}

$workflow = [IO.File]::ReadAllText($workflowPath)
$requiredWorkflowMarkers = @(
    "vars.SIGNPATH_ENABLED == 'true'",
    "github.repository == 'Zendo-GIT/Intel-Handheld-and-ARC-GPU-laboratory'",
    'actions: read',
    'SIGNPATH_API_TOKEN',
    'SIGNPATH_ORGANIZATION_ID',
    'SIGNPATH_PROJECT_SLUG',
    'SIGNPATH_RELEASE_POLICY_SLUG',
    'SIGNPATH_TEST_POLICY_SLUG',
    'SIGNPATH_TEST_EXPECTED_SIGNER',
    'SIGNPATH_TEST_CERTIFICATE_THUMBPRINT',
    'clawlab-vrr-release',
    'Prepare-SignPathBundle.ps1',
    'Verify-SignPathTestBundle.ps1',
    'Finalize-SignPathRelease.ps1',
    'Create GitHub build-provenance attestations'
)
foreach ($marker in $requiredWorkflowMarkers) {
    Assert-ClawLabSigningCondition `
        -Condition $workflow.Contains($marker) `
        -Message "Signing workflow marker is missing: $marker"
}
Assert-ClawLabSigningCondition `
    -Condition (-not $workflow.Contains('SIGNPATH_EXTENDED_VERIFICATION_TOKEN')) `
    -Message 'The workflow still references the obsolete SignPath extended-verification token.'

$actionMatches = [regex]::Matches($workflow, '(?m)^\s*uses:\s*[^@\r\n]+@([^\s#]+)')
Assert-ClawLabSigningCondition `
    -Condition ($actionMatches.Count -ge 4) `
    -Message 'Expected pinned GitHub Actions were not found.'
foreach ($match in $actionMatches) {
    $reference = $match.Groups[1].Value
    Assert-ClawLabSigningCondition `
        -Condition ([regex]::IsMatch($reference, '^[a-f0-9]{40}$')) `
        -Message "A GitHub Action is not pinned to a full commit SHA: $($match.Value.Trim())"
}

$xml = [Xml.XmlDocument]::new()
$xml.PreserveWhitespace = $true
$xml.Load($artifactConfigurationPath)
$namespace = [Xml.XmlNamespaceManager]::new($xml.NameTable)
$namespace.AddNamespace('s', 'http://signpath.io/artifact-configuration/v1')
Assert-ClawLabSigningCondition `
    -Condition ($null -ne $xml.SelectSingleNode('/s:artifact-configuration/s:zip-file/s:zip-file[@path="ClawLab-VRR-Signing-Bundle.zip"]', $namespace)) `
    -Message 'The SignPath configuration does not model the GitHub wrapper ZIP and signing bundle.'
Assert-ClawLabSigningCondition `
    -Condition ($xml.SelectNodes('//s:pe-file', $namespace).Count -eq 1) `
    -Message 'The artifact configuration must contain exactly one PE file.'
$psInclude = $xml.SelectSingleNode('//s:powershell-file-set/s:include', $namespace)
$vbsInclude = $xml.SelectSingleNode('//s:windows-script-file-set/s:include', $namespace)
Assert-ClawLabSigningCondition `
    -Condition ($null -ne $psInclude -and $psInclude.GetAttribute('min-matches') -ceq '18' -and $psInclude.GetAttribute('max-matches') -ceq '18') `
    -Message 'The PowerShell SignPath scope must be exactly 18 files.'
Assert-ClawLabSigningCondition `
    -Condition ($null -ne $vbsInclude -and $vbsInclude.GetAttribute('min-matches') -ceq '3' -and $vbsInclude.GetAttribute('max-matches') -ceq '3') `
    -Message 'The VBScript SignPath scope must be exactly three files.'

$policy = [IO.File]::ReadAllText($codeSigningPolicyPath)
$policyNormalized = [regex]::Replace($policy, '\s+', ' ')
foreach ($policyMarker in @(
        '# Code signing policy',
        'Free code signing is provided by [SignPath.io]',
        'certificate by [SignPath Foundation]',
        'committer and reviewer: [Zendo-GIT]',
        'release signing approver: [Zendo-GIT]',
        'will not transfer any information to other networked systems unless specifically requested')) {
    Assert-ClawLabSigningCondition `
        -Condition $policyNormalized.Contains($policyMarker) `
        -Message "Code-signing policy marker is missing: $policyMarker"
}

$publicTrustFiles = @(
    Get-ChildItem -LiteralPath $kitRoot -Recurse -File |
        Where-Object { $_.Extension -in @('.md', '.ps1') }
)
$publicTrustFiles += Get-Item -LiteralPath $codeSigningPolicyPath
$publicTrustFiles += Get-Item -LiteralPath $workflowPath
$publicTrustFiles += Get-Item -LiteralPath $artifactConfigurationPath
foreach ($publicFile in $publicTrustFiles) {
    $text = [IO.File]::ReadAllText($publicFile.FullName)
    Assert-ClawLabSigningCondition `
        -Condition (-not [regex]::IsMatch($text, '(?i)\bDavid\b')) `
        -Message "A forbidden private first name appears in public signing material: $($publicFile.FullName)"
}

$bootstrap = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Install-PinnedRoslyn.ps1'))
Assert-ClawLabSigningCondition `
    -Condition $bootstrap.Contains('070912A960C1533E6885A791FD5C8A6497BACFDE6F6B75C12A2D11AFCCB81249') `
    -Message 'The pinned Roslyn package SHA-256 is missing.'
Assert-ClawLabSigningCondition `
    -Condition $bootstrap.Contains('Microsoft Corporation') `
    -Message 'The pinned compiler Authenticode publisher check is missing.'

$nestedProbeRoot = Join-Path ([IO.Path]::GetTempPath()) (
    'ClawLab-SignPath-Nested-Probe-' + [Guid]::NewGuid().ToString('N'))
$nestedProbeScripts = Join-Path $nestedProbeRoot 'scripts\nested'
[IO.Directory]::CreateDirectory($nestedProbeScripts) | Out-Null
try {
    [IO.File]::WriteAllText(
        (Join-Path $nestedProbeScripts 'unexpected.ps1'),
        "# rejection probe`r`n",
        [Text.Encoding]::ASCII)
    $nestedRejected = $false
    try { [void](Get-ClawLabRuntimeSignableFiles -PackageRoot $nestedProbeRoot) }
    catch { $nestedRejected = $true }
    Assert-ClawLabSigningCondition `
        -Condition $nestedRejected `
        -Message 'A nested runtime-signable file escaped the signing-scope guard.'
}
finally {
    $nestedProbeFull = [IO.Path]::GetFullPath($nestedProbeRoot)
    $systemTempForProbe = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
    if ($nestedProbeFull.StartsWith(
            $systemTempForProbe + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase) -and
        (Test-Path -LiteralPath $nestedProbeFull -PathType Container)) {
        [IO.Directory]::Delete($nestedProbeFull, $true)
    }
}

$integrationResult = 'NOT_REQUESTED'
$deterministicHelperHash = $null
$unsignedBundleHash = $null
if ($IncludeBuild) {
    $temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) (
        'ClawLab-SignPath-Kit-Test-' + [Guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($temporaryRoot) | Out-Null
    try {
        $compilerCache = Join-Path ([IO.Path]::GetTempPath()) 'ClawLab-Pinned-Roslyn-4.14.0'
        $roslyn = & (Join-Path $PSScriptRoot 'Install-PinnedRoslyn.ps1') `
            -DestinationDirectory $compilerCache
        $env:CLAWLAB_ROSLYN_CSC = [string]$roslyn.Compiler

        $helperBuilder = Join-Path $projectRoot 'tools\CursorRefreshHelper\Build-CursorRefreshHelper.ps1'
        $firstHelper = & $helperBuilder -OutputDirectory (Join-Path $temporaryRoot 'helper-a') `
            -RequireDeterministic
        $secondHelper = & $helperBuilder -OutputDirectory (Join-Path $temporaryRoot 'helper-b') `
            -RequireDeterministic
        Assert-ClawLabSigningCondition `
            -Condition ([string]$firstHelper.SHA256 -ceq [string]$secondHelper.SHA256) `
            -Message 'Pinned Roslyn did not produce a byte-identical helper across two output paths.'
        $deterministicHelperHash = [string]$firstHelper.SHA256

        $prepare = & (Join-Path $PSScriptRoot 'Prepare-SignPathBundle.ps1') `
            -Version $Version -OutputDirectory (Join-Path $temporaryRoot 'unsigned')
        Assert-ClawLabSigningCondition `
            -Condition ([string]$prepare.Result -ceq 'PASS' -and [int]$prepare.SignableFiles -eq 22) `
            -Message 'The full unsigned signing-bundle preparation did not pass.'
        $unsignedBundleHash = [string]$prepare.BundleSha256

        $expandedRoot = Join-Path $temporaryRoot 'expanded'
        Expand-ClawLabSafeZip -ArchivePath ([string]$prepare.Bundle) `
            -DestinationDirectory $expandedRoot
        $packageRoot = Join-Path $expandedRoot 'MSI-Claw-Intel-VRR-Range-Fix'
        Assert-ClawLabSigningCondition `
            -Condition (-not (Test-Path -LiteralPath (Join-Path $packageRoot 'FILES_SHA256.txt'))) `
            -Message 'The unsigned signing input unexpectedly contains a post-signing manifest.'
        $signables = @(Get-ClawLabRuntimeSignableFiles -PackageRoot $packageRoot)
        Assert-ClawLabSigningCondition `
            -Condition ($signables.Count -eq 22) `
            -Message 'The prepared signing input does not contain exactly 22 signable files.'
        foreach ($file in $signables) {
            $signature = Get-AuthenticodeSignature -LiteralPath $file.FullName
            Assert-ClawLabSigningCondition `
                -Condition ([string]$signature.Status -ceq 'NotSigned') `
                -Message "The unsigned test bundle contains a signed file: $($file.Name)"
        }

        $finalizerRejectedUnsigned = $false
        try {
            & (Join-Path $PSScriptRoot 'Finalize-SignPathRelease.ps1') `
                -SignedBundlePath ([string]$prepare.Bundle) `
                -Version $Version `
                -OutputDirectory (Join-Path $temporaryRoot 'must-not-finalize') | Out-Null
        }
        catch {
            $finalizerRejectedUnsigned = $true
        }
        Assert-ClawLabSigningCondition `
            -Condition $finalizerRejectedUnsigned `
            -Message 'The finalizer accepted an unsigned bundle.'

        $testVerifierRejectedUnsigned = $false
        try {
            & (Join-Path $PSScriptRoot 'Verify-SignPathTestBundle.ps1') `
                -SignedBundlePath ([string]$prepare.Bundle) `
                -Version $Version `
                -ExpectedSigner 'ClawLab Test Certificate' `
                -ExpectedThumbprint ('0' * 40) `
                -OutputDirectory (Join-Path $temporaryRoot 'must-not-verify-test') | Out-Null
        }
        catch {
            $testVerifierRejectedUnsigned = $true
        }
        Assert-ClawLabSigningCondition `
            -Condition $testVerifierRejectedUnsigned `
            -Message 'The test-certificate verifier accepted an unsigned bundle.'
        $integrationResult = 'PASS'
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

[pscustomobject]@{
    Result = 'PASS'
    PowerShellScriptsParsed = $powerShellFiles.Count
    GitHubActionsPinned = $actionMatches.Count
    SignPathPeFiles = 1
    SignPathPowerShellFiles = 18
    SignPathWindowsScriptFiles = 3
    PrivateNameScan = 'PASS'
    IntegrationBuild = $integrationResult
    DeterministicHelperSha256 = $deterministicHelperHash
    UnsignedBundleSha256 = $unsignedBundleHash
}
