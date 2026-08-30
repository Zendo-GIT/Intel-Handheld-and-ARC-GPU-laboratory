[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-Test {
    param([Parameter(Mandatory)][bool]$Condition, [Parameter(Mandatory)][string]$Message)
    if (-not $Condition) { throw $Message }
}

$root = Split-Path -Parent $PSScriptRoot
$runtimeRoot = if (Test-Path -LiteralPath (Join-Path $root 'scripts\MSI-Claw-VRR-Fix.ps1') -PathType Leaf) {
    Join-Path $root 'scripts'
}
else { $root }
$corePath = Join-Path $runtimeRoot 'MSI-Claw-VRR-Fix.ps1'
$coordinatorPath = Join-Path $runtimeRoot 'ClawLab-VRR-Transaction.ps1'
$policyPath = Join-Path $runtimeRoot 'ArcSync-Range-Policy.ps1'
$core = [IO.File]::ReadAllText($corePath)
$coordinator = [IO.File]::ReadAllText($coordinatorPath)
$policy = [IO.File]::ReadAllText($policyPath)

$privateRepairActions = @(
    'Repair30', 'Repair48',
    'Repair48_144', 'Repair48_165', 'Repair48_180', 'Repair48_192',
    'Repair30_144', 'Repair30_165', 'Repair30_180', 'Repair30_192'
)
foreach ($action in $privateRepairActions) {
    Assert-Test -Condition ($core.Contains("'$action'")) `
        -Message "The private core action $action is missing."
}

$historicalVersions = @(
    '1.0.0', '1.0.1', '1.0.2', '1.0.3',
    '2.0.0', '2.0.1', '2.0.2', '2.0.3',
    '2.1.0', '2.1.1', '2.1.2',
    '2.2.0', '2.2.1', '2.3.0'
)
foreach ($version in $historicalVersions) {
    Assert-Test -Condition ($core.Contains("'$version'") -and $coordinator.Contains("'$version'")) `
        -Message "Same-profile migration does not recognize historical release $version in both trust boundaries."
}
foreach ($marker in @(
        "`$preManagedRecordUpgradeVersions = @('1.0.0', '1.0.1')",
        'function Complete-SameProfileUpgradeMetadata',
        'function Test-SameProfileUpgradeVersionSupportsMode',
        'experimentalUpgradeModesByVersion',
        'MigratedFromFixVersion',
        'MigratedFromSchemaVersion',
        'SourceSchemaVersion',
        '$backupSchema -notin @(1, 2)',
        '$schema -lt 1 -or $schema -gt 4',
        '$expectedRecordRegistryPath',
        '$currentPanelInstanceId',
        '$expectedPanelInstancePrefix',
        'Test-IsExperimentalOverclockMode -Mode $DesiredMode',
        'Same-profile repair requires the exact requested Intel profile to still be active.',
        'LowFpsSolutionEnabled',
        'HighFpsSolutionEnabled'
    )) {
    Assert-Test -Condition $core.Contains($marker) `
        -Message "The historical same-profile migration proof/converter is missing: $marker"
}

# Stable installs and repairs must return Windows to 120 Hz; a confirmed or
# startup-applied experimental profile must select its own declared maximum.
Assert-Test -Condition $core.Contains('function Set-Safe120DisplayMode') `
    -Message 'The stable 120 Hz display-mode verifier is missing.'
Assert-Test -Condition ($core.Contains('Set-VerifiedDisplayRefresh -RefreshHz 120') -and
    $core.Contains('Set-VerifiedDisplayRefresh -RefreshHz ([int]$mode.MaximumHz)') -and
    $core.Contains('Set-VerifiedDisplayRefresh -RefreshHz ([int]$expectedMaximumHz)')) `
    -Message 'Profile installers/startup no longer enforce the selected profile maximum refresh.'
Assert-Test -Condition $core.Contains('function Assert-SameModeRepairAllowed') `
    -Message 'The private repair entry point has no independent core-side verifier.'
foreach ($marker in @(
        '$DesiredMode -notin $managedModeNames',
        "@('CONSISTENT', 'INCONSISTENT_RESTORE_REQUIRED')",
        'Get-OriginalProfile',
        'Get-ManagedModeRecord',
        '$experimentalTrialStatePath',
        '$experimentalTrialTaskName',
        "[string]`$lfc.ToolVersion -ne '2.0.7'",
        'LfcTransition.BackupPresent',
        'LfcBackupIdentity.Accepted',
        'RestoreTombstonePresent',
        'RestoreFinalizedPresent'
    )) {
    Assert-Test -Condition $core.Contains($marker) `
        -Message "The core same-profile repair proof is missing: $marker"
}

$normalTransitionStart = $policy.IndexOf('function Test-ClawLabProfileTransitionAllowed', [StringComparison]::Ordinal)
$repairPolicyStart = $policy.IndexOf('function Get-ClawLabSameProfileRepairDisposition', [StringComparison]::Ordinal)
Assert-Test -Condition ($normalTransitionStart -ge 0 -and $repairPolicyStart -gt $normalTransitionStart) `
    -Message 'Could not isolate the normal transition policy.'
$normalTransition = $policy.Substring($normalTransitionStart, $repairPolicyStart - $normalTransitionStart)
Assert-Test -Condition (-not $normalTransition.Contains('INCONSISTENT_RESTORE_REQUIRED')) `
    -Message 'The public profile-transition guard was incorrectly widened for repair.'

foreach ($marker in @(
        "if ([string]`$installDisposition.Disposition -eq 'REPAIRABLE_SAME_MODE')",
        'Get-ClawLabRequestedProfileIdentity -RequestedAction $RequestedAction',
        '[string]$repairProfile.RepairAction',
        'Assert-ClawLabExperimentalRepairVerified',
        '-CoreAction $vrrCoreAction'
    )) {
    Assert-Test -Condition $coordinator.Contains($marker) `
        -Message "The coordinator repair routing is missing: $marker"
}

foreach ($marker in @(
        "'ReportedEdidSha256' -in `$Panel.PSObject.Properties.Name",
        'ActiveEdidSha256 = $activeEdidSha256',
        'Add-Member -InputObject $panel -NotePropertyName ReportedEdidSha256'
    )) {
    Assert-Test -Condition $core.Contains($marker) `
        -Message "The live registry EDID status binding is missing: $marker"
}

foreach ($bat in @(Get-ChildItem -LiteralPath $root -Filter '*.bat' -File -Recurse)) {
    $text = [IO.File]::ReadAllText($bat.FullName)
    Assert-Test -Condition ($text -notmatch 'Repair(?:30|48)(?:_(?:144|165|180|192))?') `
        -Message "A public BAT exposes a private repair action: $($bat.FullName)"
}

[pscustomobject]@{
    Test = 'Stable and experimental same-profile repair entry points'
    PublicTransitionGuardUnchanged = $true
    PrivateRepairActions = $privateRepairActions
    Result = 'PASS'
}
