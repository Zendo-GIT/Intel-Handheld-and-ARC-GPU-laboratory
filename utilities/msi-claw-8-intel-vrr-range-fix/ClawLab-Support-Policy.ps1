# ClawLab support-policy and consistency-analysis rules.
# All functions are pure: they classify already collected data and do not query
# or change the local system.

Set-StrictMode -Version 2.0

function Get-ClawLabNestedValue {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$Object,
        [Parameter(Mandatory = $true)][string[]]$Path,
        [AllowNull()][object]$Default = $null
    )

    $current = $Object
    foreach ($name in $Path) {
        if ($null -eq $current) { return $Default }
        if ($current -is [Collections.IList] -and $current -isnot [string]) {
            $index = 0
            if (-not [int]::TryParse([string]$name, [ref]$index) -or
                $index -lt 0 -or $index -ge $current.Count) {
                return $Default
            }
            $current = $current[$index]
            continue
        }
        if ($current -is [Collections.IDictionary]) {
            if (-not $current.Contains($name)) { return $Default }
            $current = $current[$name]
            continue
        }
        $property = $current.PSObject.Properties[$name]
        if ($null -eq $property) { return $Default }
        $current = $property.Value
    }
    if ($null -eq $current) { return $Default }
    return $current
}

function Test-ClawLabMeaningfulTechnicalDescription {
    [CmdletBinding()]
    param([AllowNull()][AllowEmptyString()][string]$Value)

    if ([string]::IsNullOrWhiteSpace($Value)) { return $false }
    $normalized = ([regex]::Replace($Value.Trim(), '\s+', ' '))
    if ($normalized.Length -lt 40) { return $false }
    $marketingOnlyPatterns = @(
        '^optim(ize|ise|ized|ised|isation|ization)',
        '^improv(e|ed|ement)',
        '^better (gaming|performance|network)',
        '^disable(d)? telemetry$',
        '^debloat(ed)?$',
        '^gaming tweak(s)?$'
    )
    foreach ($pattern in $marketingOnlyPatterns) {
        if ($normalized -match "(?i)$pattern") { return $false }
    }
    return $true
}

function Get-ClawLabQuestionnaireCompleteness {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Questionnaire)

    $missing = New-Object 'System.Collections.Generic.List[string]'
    $required = @(
        @('Privacy', 'PrivacyNoticeAccepted'),
        @('Privacy', 'NoPersonalDataConfirmed'),
        @('SupportPolicy', 'PolicyAccepted'),
        @('WindowsOrigin', 'Type'),
        @('WindowsOrigin', 'SourceNameVersion'),
        @('SystemModification', 'ModifiedAfterInstallation'),
        @('SystemModification', 'ExactTechnicalChangesKnown'),
        @('ThirdParty', 'CruEverUsed'),
        @('ThirdParty', 'ConflictingVrrEdidToolsDisabled'),
        @('Incident', 'TargetProfile'),
        @('Incident', 'ProblemSummary'),
        @('Incident', 'StepsToReproduce'),
        @('Incident', 'RestartedAfterLastChange')
    )
    foreach ($path in $required) {
        $value = Get-ClawLabNestedValue -Object $Questionnaire -Path $path
        if ($null -eq $value -or [string]::IsNullOrWhiteSpace([string]$value)) {
            $missing.Add(($path -join '.'))
        }
    }

    foreach ($consentPath in @(
            @('Privacy', 'PrivacyNoticeAccepted'),
            @('Privacy', 'NoPersonalDataConfirmed')
        )) {
        $value = [string](Get-ClawLabNestedValue -Object $Questionnaire -Path $consentPath)
        if ($value -ne 'YES') { $missing.Add(($consentPath -join '.') + '=YES') }
    }

    return [pscustomobject]@{
        Complete = ($missing.Count -eq 0)
        MissingOrInvalid = @($missing | Sort-Object -Unique)
    }
}

function Test-ClawLabQuestionnaireDocumentsCustomWindows {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Questionnaire)

    $known = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('SystemModification', 'ExactTechnicalChangesKnown'))
    $description = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('SystemModification', 'TechnicalChangeDescription'))
    $build = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('SystemModification', 'BuildToolNameAndVersion'))
    $preset = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('SystemModification', 'PresetOrConfiguration'))
    $technical = Test-ClawLabMeaningfulTechnicalDescription -Value $description
    if ($known -ne 'YES' -or -not $technical -or
        [string]::IsNullOrWhiteSpace($build) -or
        [string]::IsNullOrWhiteSpace($preset)) {
        return $false
    }

    $tools = @(Get-ClawLabNestedValue -Object $Questionnaire -Path @('ThirdParty', 'Tools') -Default @())
    foreach ($tool in $tools) {
        $name = [string](Get-ClawLabNestedValue -Object $tool -Path @('Name'))
        $version = [string](Get-ClawLabNestedValue -Object $tool -Path @('Version'))
        $changes = [string](Get-ClawLabNestedValue -Object $tool -Path @('TechnicalChanges'))
        if ([string]::IsNullOrWhiteSpace($name) -or
            [string]::IsNullOrWhiteSpace($version) -or
            -not (Test-ClawLabMeaningfulTechnicalDescription -Value $changes)) {
            return $false
        }
    }
    return $true
}

function Test-ClawLabCriticalDiagnosticComplete {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$AutomatedDiagnostics)

    foreach ($section in @(
            'Windows', 'Security', 'RelevantAcl', 'Graphics', 'ClawLab', 'KnownThirdParty'
        )) {
        $success = Get-ClawLabNestedValue -Object $AutomatedDiagnostics -Path @($section, 'Success')
        if ($success -ne $true) { return $false }
    }
    return $true
}

function Get-ClawLabManagedEdidState {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$AutomatedDiagnostics)

    return [string](Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('ClawLab', 'Data', 'Vrr', 'Data', 'EdidOverride') -Default '')
}

function Test-ClawLabConflictingVrrEdidState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Questionnaire,
        [Parameter(Mandatory = $true)][object]$AutomatedDiagnostics
    )

    $disabled = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('ThirdParty', 'ConflictingVrrEdidToolsDisabled'))
    if ($disabled -ne 'YES') { return $true }

    $overrideCount = [int](Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('KnownThirdParty', 'Data', 'ActiveEdidOverrideValueCount') -Default 0)
    $managedEdid = Get-ClawLabManagedEdidState -AutomatedDiagnostics $AutomatedDiagnostics
    if ($overrideCount -gt 0 -and
        -not $managedEdid.StartsWith('CLAWLAB_', [StringComparison]::OrdinalIgnoreCase)) {
        return $true
    }
    return $false
}

function New-ClawLabConsistencyFinding {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][ValidateSet('INFO', 'WARNING', 'CONFLICT')][string]$Severity,
        [Parameter(Mandatory = $true)][string]$Code,
        [Parameter(Mandatory = $true)][string]$Message,
        [AllowNull()][AllowEmptyString()][string]$Evidence
    )

    return [pscustomobject][ordered]@{
        Severity = $Severity
        Code = $Code
        Message = $Message
        Evidence = $Evidence
    }
}

function Get-ClawLabConsistencyAnalysis {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Questionnaire,
        [Parameter(Mandatory = $true)][object]$AutomatedDiagnostics,
        [Parameter(Mandatory = $true)][string]$DiagnosticId
    )

    $findings = New-Object 'System.Collections.Generic.List[object]'
    $modified = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('SystemModification', 'ModifiedAfterInstallation'))
    $tools = @(Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('KnownThirdParty', 'Data', 'TargetedMatches') -Default @())
    $modificationTools = @($tools | Where-Object {
            [string]$_.Category -match 'WINDOWS_(IMAGE_)?MODIFICATION_TOOL'
        })
    if ($modified -eq 'NO' -and $modificationTools.Count -gt 0) {
        $findings.Add((New-ClawLabConsistencyFinding -Severity 'CONFLICT' `
                -Code 'MODIFICATION_TOOL_DETECTED_BUT_DENIED' `
                -Message 'The questionnaire reports no Windows modifications, but a targeted Windows-modification tool was detected.' `
                -Evidence (($modificationTools.Key | Sort-Object -Unique) -join ', ')))
    }
    elseif ($modificationTools.Count -gt 0) {
        $declaredToolKeys = @(
            @(Get-ClawLabNestedValue -Object $Questionnaire `
                    -Path @('ThirdParty', 'Tools') -Default @()) |
                ForEach-Object { [string](Get-ClawLabNestedValue -Object $_ -Path @('Key')) } |
                Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
                Sort-Object -Unique
        )
        $undeclaredToolKeys = @($modificationTools.Key | Sort-Object -Unique | Where-Object {
                $_ -notin $declaredToolKeys
            })
        if ($undeclaredToolKeys.Count -gt 0) {
            $findings.Add((New-ClawLabConsistencyFinding -Severity 'WARNING' `
                    -Code 'TARGETED_MODIFICATION_TOOL_NOT_DECLARED' `
                    -Message 'A targeted Windows-modification tool was detected but was not listed in the questionnaire.' `
                    -Evidence ($undeclaredToolKeys -join ', ')))
        }
    }

    $cruEver = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('ThirdParty', 'CruEverUsed'))
    $overrideCount = [int](Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('KnownThirdParty', 'Data', 'ActiveEdidOverrideValueCount') -Default 0)
    $managedEdid = Get-ClawLabManagedEdidState -AutomatedDiagnostics $AutomatedDiagnostics
    if ($cruEver -eq 'NO' -and $overrideCount -gt 0 -and
        -not $managedEdid.StartsWith('CLAWLAB_', [StringComparison]::OrdinalIgnoreCase)) {
        $findings.Add((New-ClawLabConsistencyFinding -Severity 'CONFLICT' `
                -Code 'UNCLAIMED_EDID_OVERRIDE' `
                -Message 'An EDID override is active but is not owned by the verified ClawLab profile.' `
                -Evidence ("Active override values: $overrideCount")))
    }

    $enableLua = Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('Security', 'Data', 'Uac', 'EnableLua')
    if ($enableLua -eq 0) {
        $uacSeverity = if ($modified -eq 'NO') { 'CONFLICT' } else { 'WARNING' }
        $findings.Add((New-ClawLabConsistencyFinding -Severity $uacSeverity `
                -Code 'UAC_DISABLED' `
                -Message 'Windows UAC is disabled. This can alter elevation, task registration and recovery behavior.' `
                -Evidence 'EnableLUA=0'))
    }

    $languageMode = [string](Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('Security', 'Data', 'PowerShell', 'LanguageMode'))
    if (-not [string]::IsNullOrWhiteSpace($languageMode) -and $languageMode -ne 'FullLanguage') {
        $languageModeSeverity = if ($modified -eq 'NO') { 'CONFLICT' } else { 'WARNING' }
        $findings.Add((New-ClawLabConsistencyFinding -Severity $languageModeSeverity `
                -Code 'POWERSHELL_LANGUAGE_MODE_RESTRICTED' `
                -Message 'PowerShell is not running in FullLanguage mode; ClawLab operations may be blocked.' `
                -Evidence $languageMode))
    }

    $pendingRestart = Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('Windows', 'Data', 'PendingRestart', 'Required')
    $pendingRestartActionable = Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('Windows', 'Data', 'PendingRestart', 'Actionable') -Default $pendingRestart
    $pendingRestartDisposition = [string](Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('Windows', 'Data', 'PendingRestart', 'Disposition'))
    if ($pendingRestart -eq $true -and $pendingRestartActionable -eq $true) {
        $findings.Add((New-ClawLabConsistencyFinding -Severity 'WARNING' `
                -Code 'WINDOWS_RESTART_PENDING' `
                -Message 'Windows has a pending restart, so current task, driver or display readback may not be final.' `
                -Evidence ("PendingRestart=True; Disposition=$pendingRestartDisposition")))
    }
    elseif ($pendingRestart -eq $true -and
        $pendingRestartDisposition -eq 'BENIGN_MICROSOFT_GAMING_SERVICES_CLEANUP_ONLY') {
        $findings.Add((New-ClawLabConsistencyFinding -Severity 'INFO' `
                -Code 'BENIGN_MICROSOFT_GAMING_SERVICES_CLEANUP' `
                -Message 'Microsoft Gaming Services recreated a verified deferred proxy cleanup after startup; no actionable Windows restart warning is raised.' `
                -Evidence 'Signed byte-identical Gaming Services proxy backup; raw path excluded.'))
    }

    $health = [string](Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('ClawLab', 'Data', 'Health', 'Data', 'OverallHealth'))
    if (-not [string]::IsNullOrWhiteSpace($health) -and $health -ne 'HEALTHY') {
        $findings.Add((New-ClawLabConsistencyFinding -Severity 'WARNING' `
                -Code 'CLAWLAB_HEALTH_NOT_HEALTHY' `
                -Message 'The current ClawLab installation is not reporting a fully healthy state.' `
                -Evidence $health))
    }

    $aclRecords = @(Get-ClawLabNestedValue -Object $AutomatedDiagnostics `
        -Path @('RelevantAcl', 'Data') -Default @())
    foreach ($aclRecord in $aclRecords) {
        $label = [string](Get-ClawLabNestedValue -Object $aclRecord -Path @('Label'))
        $aclError = [string](Get-ClawLabNestedValue -Object $aclRecord -Path @('Error'))
        if (-not [string]::IsNullOrWhiteSpace($aclError)) {
            $findings.Add((New-ClawLabConsistencyFinding -Severity 'WARNING' `
                    -Code 'ACL_QUERY_FAILED' `
                    -Message 'A relevant filesystem permission set could not be read.' `
                    -Evidence $label))
            continue
        }
        if ($label -notin @(
                'CLAWLAB_PACKAGE', 'CLAWLAB_USER_STATE', 'CLAWLAB_PROTECTED_RUNTIME'
            )) {
            continue
        }
        $blockingEntries = @(
            @(Get-ClawLabNestedValue -Object $aclRecord -Path @('Access') -Default @()) |
                Where-Object {
                    [string]$_.Type -eq 'Deny' -and
                    [string]$_.PrincipalClass -in @('CURRENT_USER', 'USERS')
                }
        )
        if ($blockingEntries.Count -gt 0) {
            $findings.Add((New-ClawLabConsistencyFinding -Severity 'CONFLICT' `
                    -Code 'CLAWLAB_PATH_EXPLICITLY_DENIED' `
                    -Message 'A ClawLab package or runtime path explicitly denies access to the current user or standard users.' `
                    -Evidence $label))
        }
    }

    $origin = [string](Get-ClawLabNestedValue -Object $Questionnaire `
        -Path @('WindowsOrigin', 'Type'))
    if ($origin -in @('OTHER', 'UNKNOWN') -and
        -not (Test-ClawLabQuestionnaireDocumentsCustomWindows -Questionnaire $Questionnaire)) {
        $findings.Add((New-ClawLabConsistencyFinding -Severity 'CONFLICT' `
                -Code 'WINDOWS_ORIGIN_NOT_TECHNICALLY_DOCUMENTED' `
                -Message 'The Windows source or post-install changes are not documented precisely enough for support review.' `
                -Evidence $origin))
    }

    if (-not (Test-ClawLabCriticalDiagnosticComplete -AutomatedDiagnostics $AutomatedDiagnostics)) {
        $findings.Add((New-ClawLabConsistencyFinding -Severity 'WARNING' `
                -Code 'AUTOMATED_DIAGNOSTIC_PARTIAL' `
                -Message 'One or more critical read-only diagnostic sections could not be collected.' `
                -Evidence 'Review section-level Error fields.'))
    }

    $conflictCount = @($findings | Where-Object Severity -eq 'CONFLICT').Count
    $warningCount = @($findings | Where-Object Severity -eq 'WARNING').Count
    $informationalCount = @($findings | Where-Object Severity -eq 'INFO').Count
    $state = if ($conflictCount -gt 0) { 'CONFLICT' }
    elseif ($warningCount -gt 0) { 'WARNING' }
    else { 'CONSISTENT' }

    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticId = $DiagnosticId
        State = $state
        ConflictCount = $conflictCount
        WarningCount = $warningCount
        InformationalCount = $informationalCount
        Findings = $findings.ToArray()
    }
}

function Get-ClawLabSupportEligibility {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Questionnaire,
        [Parameter(Mandatory = $true)][object]$AutomatedDiagnostics,
        [Parameter(Mandatory = $true)][object]$ConsistencyAnalysis,
        [Parameter(Mandatory = $true)][bool]$PrivacyValid,
        [Parameter(Mandatory = $true)][string]$DiagnosticId
    )

    $reasons = New-Object 'System.Collections.Generic.List[string]'
    $actions = New-Object 'System.Collections.Generic.List[string]'
    $completeness = Get-ClawLabQuestionnaireCompleteness -Questionnaire $Questionnaire
    $status = $null

    if (-not $PrivacyValid) {
        $status = 'PRIVACY_VALIDATION_FAILED'
        $reasons.Add('The fail-closed privacy scan found data that cannot be included safely.')
        $actions.Add('Do not share the diagnostic folder. Correct the privacy findings and collect a new report.')
    }
    elseif (-not $completeness.Complete) {
        $status = 'INCOMPLETE_QUESTIONNAIRE'
        $reasons.Add('The mandatory support questionnaire is incomplete or a required acknowledgement was declined.')
        $actions.Add('Run the full support diagnostic again and complete every mandatory field.')
    }
    elseif (Test-ClawLabConflictingVrrEdidState -Questionnaire $Questionnaire `
            -AutomatedDiagnostics $AutomatedDiagnostics) {
        $status = 'UNSUPPORTED_CONFLICTING_VRR_EDID_TOOL'
        $reasons.Add('An incompatible VRR or EDID writer is active, not disabled or not attributable to ClawLab.')
        $actions.Add('Disable or remove the conflicting tool. If CRU was ever used, run the official reset-all.exe and restart Windows.')
    }
    elseif (-not (Test-ClawLabCriticalDiagnosticComplete -AutomatedDiagnostics $AutomatedDiagnostics)) {
        $status = 'PARTIAL_DIAGNOSTIC'
        $reasons.Add('Critical read-only measurements could not be completed on this Windows installation.')
        $actions.Add('Review the section errors. Restore the blocked Windows management components before requesting support.')
    }
    elseif ([string]$ConsistencyAnalysis.State -eq 'CONFLICT') {
        $status = 'UNSUPPORTED_UNDOCUMENTED_CUSTOM_WINDOWS'
        $reasons.Add('The questionnaire conflicts with one or more targeted read-only system measurements.')
        $actions.Add('Review every conflict in ClawLab-Consistency-Analysis.json and document or remove its cause before requesting support.')
    }
    else {
        $origin = [string](Get-ClawLabNestedValue -Object $Questionnaire -Path @('WindowsOrigin', 'Type'))
        $modified = [string](Get-ClawLabNestedValue -Object $Questionnaire `
            -Path @('SystemModification', 'ModifiedAfterInstallation'))
        $policyEligible = [string](Get-ClawLabNestedValue -Object $Questionnaire `
            -Path @('SupportPolicy', 'PolicyAccepted'))
        $official = $origin -in @(
            'MICROSOFT_OFFICIAL_ISO',
            'MSI_FACTORY_PREINSTALLED',
            'MSI_OFFICIAL_RECOVERY'
        )
        if ($policyEligible -ne 'YES') {
            $status = 'UNSUPPORTED_UNDOCUMENTED_CUSTOM_WINDOWS'
            $reasons.Add('The user declared that the Windows origin or modifications do not meet the ClawLab support policy.')
            $actions.Add('Use an official unmodified Microsoft/MSI Windows installation, or document every technical modification exactly.')
        }
        elseif ($official -and $modified -eq 'NO') {
            $status = 'FULL_SUPPORT_ELIGIBLE'
            $reasons.Add('The declared Windows origin is official and no post-install system modification was reported.')
            $actions.Add('Attach the generated ZIP and Diagnostic ID to the ClawLab support issue.')
        }
        elseif (Test-ClawLabQuestionnaireDocumentsCustomWindows -Questionnaire $Questionnaire) {
            $status = 'DOCUMENTED_CUSTOM_WINDOWS_REVIEWABLE'
            $reasons.Add('The Windows modifications are custom but documented with technical detail sufficient for manual review.')
            $actions.Add('Support is best-effort. Attach the ZIP and keep the exact build, preset and configuration export available.')
        }
        else {
            $status = 'UNSUPPORTED_UNDOCUMENTED_CUSTOM_WINDOWS'
            $reasons.Add('The Windows source or modifications are unknown, incomplete or described only by non-technical claims.')
            $actions.Add('Reproduce on an official Microsoft/MSI Windows installation, or document every technical modification exactly.')
        }
    }

    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticId = $DiagnosticId
        Eligibility = $status
        QuestionnaireComplete = [bool]$completeness.Complete
        MissingQuestionnaireFields = @($completeness.MissingOrInvalid)
        ConsistencyState = [string]$ConsistencyAnalysis.State
        Reasons = $reasons.ToArray()
        RecommendedActions = $actions.ToArray()
        DecisionIsAutomatic = $true
        HumanReviewCanOverride = ($status -eq 'DOCUMENTED_CUSTOM_WINDOWS_REVIEWABLE')
    }
}
