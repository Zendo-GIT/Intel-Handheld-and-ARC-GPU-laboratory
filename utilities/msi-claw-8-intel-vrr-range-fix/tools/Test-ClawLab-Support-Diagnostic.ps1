[CmdletBinding()]
param()

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$packageRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$runtimeRoot = if (Test-Path -LiteralPath (Join-Path $packageRoot 'scripts\ClawLab-Support-Diagnostic.ps1') -PathType Leaf) {
    Join-Path $packageRoot 'scripts'
}
else { $packageRoot }

function Assert-ClawLabDiagnosticTest {
    param(
        [Parameter(Mandatory = $true)][bool]$Condition,
        [Parameter(Mandatory = $true)][string]$Message
    )
    if (-not $Condition) { throw $Message }
}

function Copy-ClawLabTestObject {
    param([Parameter(Mandatory = $true)][object]$Value)
    return ($Value | ConvertTo-Json -Depth 24 | ConvertFrom-Json)
}

function New-ClawLabTestQuestionnaire {
    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticToolVersion = '3.0.0'
        DiagnosticId = 'CLAWLAB-20260823-120000-A1B2C3'
        CaseLabel = 'public_test'
        CompletedAt = '2026-08-23T12:00:00+02:00'
        Privacy = [ordered]@{
            PrivacyNoticeAccepted = 'YES'
            NoPersonalDataConfirmed = 'YES'
            OfflineOnlyAcknowledged = 'YES'
        }
        SupportPolicy = [ordered]@{
            PolicyAccepted = 'YES'
            ModifiedWindowsSupportIsConditional = 'YES'
        }
        WindowsOrigin = [ordered]@{
            Type = 'MICROSOFT_OFFICIAL_ISO'
            SourceNameVersion = 'Official Microsoft Windows 11 ISO 24H2'
        }
        SystemModification = [ordered]@{
            ModifiedAfterInstallation = 'NO'
            ExactTechnicalChangesKnown = 'YES'
            BuildToolNameAndVersion = 'NOT_APPLICABLE'
            PresetOrConfiguration = 'NOT_APPLICABLE'
            TechnicalChangeDescription = 'No post-install system modification declared.'
            ChangeCategories = 'NONE_DECLARED'
        }
        ThirdParty = [ordered]@{
            Tools = @()
            CruEverUsed = 'NO'
            CruResetAllThenRestart = 'NOT_APPLICABLE'
            ConflictingVrrEdidToolsDisabled = 'YES'
        }
        Incident = [ordered]@{
            TargetProfile = '30-120'
            ProblemSummary = 'The profile installer requires a support diagnostic review.'
            StepsToReproduce = 'Restore, restart, run the stable profile installer, then check status.'
            IntelDriverUpdated = 'NO'
            RestartedAfterLastChange = 'YES'
            ActionsAlreadyTried = 'Restarted Windows and ran CHECK_STATUS.bat.'
        }
    }
}

function New-ClawLabTestDiagnostics {
    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticId = 'CLAWLAB-20260823-120000-A1B2C3'
        CollectedAt = '2026-08-23T12:00:00+02:00'
        ReadOnlyCollection = $true
        OfflineCollection = $true
        NetworkAccessPerformed = $false
        GeneralSoftwareInventoryCollected = $false
        PersonalFilesInspected = $false
        Windows = [pscustomobject]@{
            Success = $true
            Data = [pscustomobject]@{
                Manufacturer = 'Micro-Star International Co., Ltd.'
                Model = 'MSI Claw 8 AI+ A2VM'
                PendingRestart = [pscustomobject]@{
                    Required = $false
                    Actionable = $false
                    Disposition = 'NONE'
                    ReasonCount = 0
                    Reasons = @()
                    PendingFileOperations = [pscustomobject]@{
                        Present = $false
                        OperationCount = 0
                        KnownBenignOperationCount = 0
                        OtherOperationCount = 0
                        OnlyKnownBenignCleanup = $false
                        Classifications = @()
                        Operations = @()
                        RawPathsIncluded = $false
                    }
                }
            }
            Error = $null
        }
        Security = [pscustomobject]@{
            Success = $true
            Data = [pscustomobject]@{
                Uac = [pscustomobject]@{ EnableLua = 1 }
                PowerShell = [pscustomobject]@{ LanguageMode = 'FullLanguage' }
            }
            Error = $null
        }
        RelevantAcl = [pscustomobject]@{
            Success = $true
            Data = @(
                [pscustomobject]@{
                    Label = 'CLAWLAB_PACKAGE'
                    Present = $true
                    OwnerClass = 'CURRENT_USER'
                    Access = @(
                        [pscustomobject]@{
                            PrincipalClass = 'CURRENT_USER'
                            Rights = 'FullControl'
                            Type = 'Allow'
                            Inherited = $false
                        }
                    )
                    Error = $null
                }
            )
            Error = $null
        }
        KnownThirdParty = [pscustomobject]@{
            Success = $true
            Data = [pscustomobject]@{
                TargetedMatches = @()
                ActiveEdidOverrideValueCount = 1
                GeneralSoftwareInventoryCollected = $false
                DetectionScope = @('CLAWTWEAKS', 'CRU', 'WINHANCE')
            }
            Error = $null
        }
        Graphics = [pscustomobject]@{
            Success = $true
            Data = [pscustomobject]@{
                Adapters = @([pscustomobject]@{
                        Name = 'Intel(R) Arc(TM) 140V GPU'
                        DriverVersion = '32.0.101.8974'
                    })
                Monitors = @([pscustomobject]@{
                        Active = $true
                        ProductCode = 'CSW0801'
                        FriendlyName = 'PN8007QB1-2'
                        CanonicalEdidSha256 = 'E49BC570225510B7C889ED292570F1345CAA07F5840DB57EA6998A403DB5CEF0'
                    })
            }
            Error = $null
        }
        ClawLab = [pscustomobject]@{
            Success = $true
            Data = [pscustomobject]@{
                Health = [pscustomobject]@{
                    Success = $true
                    Data = [pscustomobject]@{ OverallHealth = 'HEALTHY' }
                    Error = $null
                }
                Vrr = [pscustomobject]@{
                    Success = $true
                    Data = [pscustomobject]@{
                        FixVersion = '3.0.0'
                        State = 'CLAWLAB_30_120_ACTIVE'
                        PanelId = 'CSW0801'
                        EdidOverride = 'CLAWLAB_30_120'
                    }
                    Error = $null
                }
                Lfc = [pscustomobject]@{
                    Success = $true
                    Data = [pscustomobject]@{ LfcFixActive = $true }
                    Error = $null
                }
                Tasks = [pscustomobject]@{ Success = $true; Data = @(); Error = $null }
            }
            Error = $null
        }
    }
}

function Get-ClawLabTestDecision {
    param(
        [Parameter(Mandatory = $true)][object]$Questionnaire,
        [Parameter(Mandatory = $true)][object]$Diagnostics,
        [bool]$PrivacyValid = $true
    )
    $analysis = Get-ClawLabConsistencyAnalysis -Questionnaire $Questionnaire `
        -AutomatedDiagnostics $Diagnostics -DiagnosticId ([string]$Questionnaire.DiagnosticId)
    return Get-ClawLabSupportEligibility -Questionnaire $Questionnaire `
        -AutomatedDiagnostics $Diagnostics -ConsistencyAnalysis $analysis `
        -PrivacyValid $PrivacyValid -DiagnosticId ([string]$Questionnaire.DiagnosticId)
}

    $diagnosticScript = Join-Path $runtimeRoot 'ClawLab-Support-Diagnostic.ps1'
Assert-ClawLabDiagnosticTest -Condition (Test-Path -LiteralPath $diagnosticScript -PathType Leaf) `
    -Message 'ClawLab-Support-Diagnostic.ps1 is missing.'

$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('ClawLab-Support-Diagnostic-Test-' + [guid]::NewGuid().ToString('N'))
$resolvedTemp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
$resolvedTestRoot = [IO.Path]::GetFullPath($testRoot)
Assert-ClawLabDiagnosticTest -Condition $resolvedTestRoot.StartsWith($resolvedTemp, [StringComparison]::OrdinalIgnoreCase) `
    -Message 'The test output path is outside the Windows temporary directory.'
[IO.Directory]::CreateDirectory($resolvedTestRoot) | Out-Null

try {
    . $diagnosticScript -LibraryOnly -NonInteractive -SkipZip -OutputRoot $resolvedTestRoot
    $script:SelectedLanguage = Initialize-ClawLabLocalization -Language 'en'

    foreach ($modelCase in @(
            @('MSI Claw A1M', '', 'CLAW_A1M'),
            @('MSI Claw 7 AI+ A2VM', '', 'CLAW_7_AI_PLUS'),
            @('MSI Claw 8 AI+ A2VM', '', 'CLAW_8_AI_PLUS'),
            @('MSI Claw 8 EX AI+', '', 'CLAW_8_EX_AI_PLUS'),
            @('Unknown handheld', 'TMA2027', 'CLAW_A1M_OR_7_AI_PLUS')
        )) {
        $actual = ConvertTo-ClawLabModelToken -SystemModel $modelCase[0] -PanelKey $modelCase[1]
        Assert-ClawLabDiagnosticTest -Condition ($actual -eq $modelCase[2]) `
            -Message "Unexpected anonymous model token for $($modelCase[0]): $actual"
    }
    $aliasContext = New-ClawLabPrivacyContext -DiagnosticId 'CLAWLAB-TEST' `
        -SystemModel 'MSI Claw 8 EX AI+' -PanelKey 'CSW0801'
    Assert-ClawLabDiagnosticTest -Condition ($aliasContext.MachineAlias -eq 'CLAW_8_EX_AI_PLUS_1') `
        -Message 'The anonymous machine alias does not follow CLAW_<MODEL>_1.'

    $diagnosticSource = [IO.File]::ReadAllText($diagnosticScript, [Text.Encoding]::UTF8)
    $systemDiagnosticSource = [IO.File]::ReadAllText(
        (Join-Path $runtimeRoot 'ClawLab-System-Diagnostics.ps1'),
        [Text.Encoding]::UTF8)
    foreach ($runtimeDiagnosticMarker in @(
            'Get-ClawLabCursorRefreshRuntimeDiagnosticState',
            'SuppressedDesktopActivityEvents',
            'FrameCadenceTargetHz',
            'FrameCadenceTargetSource',
            'FramePacerBackend',
            'OBSERVED_VBLANK_DIVIDED_BY_MEAN_PRESENT_FPS_OVER_1_08',
            "VerificationBandFps = '32-35'",
            'SPECIAL_K_OFF_THEN_ON_AFTER_CURSOR_HELPER_WARMUP'
        )) {
        Assert-ClawLabDiagnosticTest `
            -Condition $systemDiagnosticSource.Contains($runtimeDiagnosticMarker) `
            -Message "The full diagnostic is missing Cursor/LFC evidence: $runtimeDiagnosticMarker"
    }
    foreach ($privacyExampleMarker in @(
            'PC_NAME -> CLAW_<MODEL>_1',
            'USER_NAME -> USER_1',
            'USER_PATH -> %USERPROFILE%',
            'no telemetry or automatic upload'
        )) {
        Assert-ClawLabDiagnosticTest -Condition $diagnosticSource.Contains($privacyExampleMarker) `
            -Message "The interactive privacy example is missing: $privacyExampleMarker"
    }

    $singleChoiceSource = (Get-Command Read-SupportDiagnosticSingleChoice).ScriptBlock.ToString()
    Assert-ClawLabDiagnosticTest -Condition $singleChoiceSource.Contains('[Console]::ReadKey($true)') `
        -Message 'Single-choice questionnaire input is not immediate-key driven.'
    foreach ($choiceFunction in @(
            'Read-SupportDiagnosticYesNoUnknown',
            'Read-SupportDiagnosticOrigin'
        )) {
        $choiceSource = (Get-Command $choiceFunction).ScriptBlock.ToString()
        Assert-ClawLabDiagnosticTest -Condition $choiceSource.Contains('Read-SupportDiagnosticSingleChoice') `
            -Message "$choiceFunction does not use immediate single-key input."
    }

    # Exercise the conditional questionnaire as an integration flow without
    # touching the console. Official stock Windows must skip custom-source and
    # modification-detail questions; custom Windows must request them.
    $script:BranchCalls = New-Object 'System.Collections.Generic.List[string]'
    $script:BranchOrigin = 'MICROSOFT_OFFICIAL_ISO'
    $script:BranchTools = @()
    $script:BranchAnswers = @{}
    function Read-SupportDiagnosticYesNoUnknown {
        param([string]$QuestionKey, [switch]$NoUnknown)
        $script:BranchCalls.Add($QuestionKey)
        if (-not $script:BranchAnswers.ContainsKey($QuestionKey)) {
            throw "Missing mocked answer for $QuestionKey"
        }
        return [string]$script:BranchAnswers[$QuestionKey]
    }
    function Read-SupportDiagnosticOrigin {
        $script:BranchCalls.Add('diag_origin_prompt')
        return $script:BranchOrigin
    }
    function Read-SupportDiagnosticOptionalText {
        param([string]$QuestionKey, [object[]]$Arguments)
        $script:BranchCalls.Add($QuestionKey)
        return 'branch_test'
    }
    function Read-SupportDiagnosticRequiredText {
        param([string]$QuestionKey, [object[]]$Arguments, [int]$MinimumLength = 1)
        $script:BranchCalls.Add($QuestionKey)
        $values = @{
            diag_origin_source_prompt = 'Custom test image 1.0'
            diag_build_tool_prompt = 'Test builder 1.0'
            diag_preset_prompt = 'Exact test preset'
            diag_technical_changes_prompt = 'Disabled one documented test service and changed one documented registry policy.'
            diag_change_categories_prompt = 'Services and registry policy'
            diag_target_profile_prompt = '30-120'
            diag_problem_prompt = 'A repeatable diagnostic branch test problem.'
            diag_steps_prompt = 'Launch the test and reproduce the same branch.'
            diag_actions_prompt = 'Restarted and retested.'
        }
        if (-not $values.ContainsKey($QuestionKey)) {
            throw "Missing mocked text for $QuestionKey"
        }
        return [string]$values[$QuestionKey]
    }
    function Read-SupportDiagnosticTools { return @($script:BranchTools) }

    $baseAnswers = @{
        support_diag_privacy_accept = 'YES'
        support_diag_no_personal_data = 'YES'
        support_policy_question = 'YES'
        diag_modified_prompt = 'NO'
        diag_driver_updated_prompt = 'NO'
        diag_restarted_prompt = 'YES'
    }
    $script:BranchAnswers = $baseAnswers.Clone()
    $stockQuestionnaire = Read-ClawLabSupportQuestionnaire -DiagnosticId 'CLAWLAB-BRANCH-STOCK' 6>$null
    Assert-ClawLabDiagnosticTest -Condition `
        ($stockQuestionnaire.WindowsOrigin.SourceNameVersion -eq 'Official Microsoft Windows ISO') `
        -Message 'Official Windows did not receive its automatic source label.'
    Assert-ClawLabDiagnosticTest -Condition `
        ($stockQuestionnaire.SystemModification.ExactTechnicalChangesKnown -eq 'NOT_APPLICABLE') `
        -Message 'Stock Windows did not skip the exact-change question.'
    Assert-ClawLabDiagnosticTest -Condition `
        ($stockQuestionnaire.ThirdParty.CruEverUsed -eq 'NO' -and
            $stockQuestionnaire.ThirdParty.CruResetAllThenRestart -eq 'NOT_APPLICABLE' -and
            'diag_origin_source_prompt' -notin $script:BranchCalls -and
            'diag_exact_changes_prompt' -notin $script:BranchCalls -and
            'diag_build_tool_prompt' -notin $script:BranchCalls -and
            'diag_cru_prompt' -notin $script:BranchCalls -and
            'diag_cru_reset_prompt' -notin $script:BranchCalls -and
            'diag_conflicts_disabled_prompt' -notin $script:BranchCalls) `
        -Message 'Stock Windows asked one or more irrelevant follow-up questions.'

    $script:BranchCalls.Clear()
    $script:BranchOrigin = 'OTHER'
    $script:BranchAnswers = $baseAnswers.Clone()
    $script:BranchAnswers['diag_exact_changes_prompt'] = 'YES'
    $customQuestionnaire = Read-ClawLabSupportQuestionnaire -DiagnosticId 'CLAWLAB-BRANCH-CUSTOM' 6>$null
    Assert-ClawLabDiagnosticTest -Condition `
        ($customQuestionnaire.SystemModification.ExactTechnicalChangesKnown -eq 'YES') `
        -Message 'Documented custom Windows lost its exact-change answer.'
    foreach ($expectedQuestion in @(
            'diag_origin_source_prompt',
            'diag_exact_changes_prompt',
            'diag_build_tool_prompt',
            'diag_preset_prompt',
            'diag_technical_changes_prompt',
            'diag_change_categories_prompt'
        )) {
        Assert-ClawLabDiagnosticTest -Condition ($expectedQuestion -in $script:BranchCalls) `
            -Message "Custom Windows did not request $expectedQuestion."
    }

    $script:BranchCalls.Clear()
    $script:BranchOrigin = 'MICROSOFT_OFFICIAL_ISO'
    $script:BranchTools = @([pscustomobject]@{
            Key = 'WINHANCE'; Name = 'WinHance'; Version = '26.06.12';
            PresetOrConfiguration = 'Documented test preset';
            TechnicalChanges = 'Applied only the exact documented test configuration.'
        })
    $script:BranchAnswers = $baseAnswers.Clone()
    $nonCruQuestionnaire = Read-ClawLabSupportQuestionnaire `
        -DiagnosticId 'CLAWLAB-BRANCH-NON-CRU-TOOL' 6>$null
    Assert-ClawLabDiagnosticTest -Condition `
        ($nonCruQuestionnaire.ThirdParty.CruEverUsed -eq 'NO' -and
            $nonCruQuestionnaire.ThirdParty.CruResetAllThenRestart -eq 'NOT_APPLICABLE' -and
            'diag_cru_prompt' -notin $script:BranchCalls -and
            'diag_cru_reset_prompt' -notin $script:BranchCalls) `
        -Message 'A non-CRU tool triggered a redundant CRU-history branch.'

    $script:BranchCalls.Clear()
    $script:BranchOrigin = 'MICROSOFT_OFFICIAL_ISO'
    $script:BranchTools = @([pscustomobject]@{
            Key = 'CRU'; Name = 'CRU'; Version = '1.5.3';
            PresetOrConfiguration = 'Default';
            TechnicalChanges = 'Used previously to create one custom display override, then reset.'
        })
    $script:BranchAnswers = $baseAnswers.Clone()
    $script:BranchAnswers['diag_cru_reset_prompt'] = 'YES'
    $script:BranchAnswers['diag_conflicts_disabled_prompt'] = 'YES'
    $cruQuestionnaire = Read-ClawLabSupportQuestionnaire -DiagnosticId 'CLAWLAB-BRANCH-CRU' 6>$null
    Assert-ClawLabDiagnosticTest -Condition `
        ($cruQuestionnaire.ThirdParty.CruEverUsed -eq 'YES' -and
            'diag_cru_prompt' -notin $script:BranchCalls -and
            'diag_cru_reset_prompt' -in $script:BranchCalls -and
            'diag_conflicts_disabled_prompt' -in $script:BranchCalls) `
        -Message 'CRU-aware branching did not skip or request the expected follow-ups.'

    # Reload the production functions after the mocked questionnaire flows.
    . $diagnosticScript -LibraryOnly -NonInteractive -SkipZip -OutputRoot $resolvedTestRoot
    $script:SelectedLanguage = Initialize-ClawLabLocalization -Language 'en'

    $questionnaire = New-ClawLabTestQuestionnaire
    $diagnostics = New-ClawLabTestDiagnostics
    $decision = Get-ClawLabTestDecision -Questionnaire $questionnaire -Diagnostics $diagnostics
    Assert-ClawLabDiagnosticTest -Condition ($decision.Eligibility -eq 'FULL_SUPPORT_ELIGIBLE') `
        -Message "Official unmodified Windows was classified as $($decision.Eligibility)."

    $syntheticGamingCleanup = Get-ClawLabPendingFileRenameDiagnosticState `
        -Values @('*1\??\C:\Windows\System32\gamingservicesproxy_13.dll.0', '') `
        -KnownBenignVerifier { param($sourcePath) -not [string]::IsNullOrWhiteSpace($sourcePath) }
    Assert-ClawLabDiagnosticTest -Condition `
        ($syntheticGamingCleanup.OperationCount -eq 1 -and
            $syntheticGamingCleanup.OnlyKnownBenignCleanup -and
            $syntheticGamingCleanup.Classifications[0] -eq 'BENIGN_MICROSOFT_GAMING_SERVICES_CLEANUP') `
        -Message 'The known Microsoft Gaming Services pending cleanup was not classified safely.'
    $syntheticGamingJson = $syntheticGamingCleanup | ConvertTo-Json -Depth 8
    Assert-ClawLabDiagnosticTest -Condition `
        (-not $syntheticGamingJson.Contains('C:\Windows') -and
            -not $syntheticGamingJson.Contains('gamingservicesproxy_13.dll.0') -and
            -not $syntheticGamingCleanup.RawPathsIncluded) `
        -Message 'The pending-operation classification leaked a raw filesystem path or filename.'

    $syntheticOtherCleanup = Get-ClawLabPendingFileRenameDiagnosticState `
        -Values @('\??\C:\Program Files\Vendor\pending.tmp', '') `
        -KnownBenignVerifier { $true }
    Assert-ClawLabDiagnosticTest -Condition `
        ($syntheticOtherCleanup.OperationCount -eq 1 -and
            -not $syntheticOtherCleanup.OnlyKnownBenignCleanup -and
            $syntheticOtherCleanup.OtherOperationCount -eq 1) `
        -Message 'An unrelated pending file operation was incorrectly classified as benign.'

    $benignPendingDiagnostics = Copy-ClawLabTestObject -Value $diagnostics
    $benignPendingDiagnostics.Windows.Data.PendingRestart.Required = $true
    $benignPendingDiagnostics.Windows.Data.PendingRestart.Actionable = $false
    $benignPendingDiagnostics.Windows.Data.PendingRestart.Disposition = `
        'BENIGN_MICROSOFT_GAMING_SERVICES_CLEANUP_ONLY'
    $benignAnalysis = Get-ClawLabConsistencyAnalysis -Questionnaire $questionnaire `
        -AutomatedDiagnostics $benignPendingDiagnostics -DiagnosticId ([string]$questionnaire.DiagnosticId)
    Assert-ClawLabDiagnosticTest -Condition `
        ($benignAnalysis.State -eq 'CONSISTENT' -and
            'WINDOWS_RESTART_PENDING' -notin @($benignAnalysis.Findings.Code) -and
            'BENIGN_MICROSOFT_GAMING_SERVICES_CLEANUP' -in @($benignAnalysis.Findings.Code) -and
            $benignAnalysis.InformationalCount -eq 1) `
        -Message 'A verified Gaming Services cleanup still raised an actionable restart warning.'

    $actionablePendingDiagnostics = Copy-ClawLabTestObject -Value $diagnostics
    $actionablePendingDiagnostics.Windows.Data.PendingRestart.Required = $true
    $actionablePendingDiagnostics.Windows.Data.PendingRestart.Actionable = $true
    $actionablePendingDiagnostics.Windows.Data.PendingRestart.Disposition = 'ACTIONABLE_RESTART_PENDING'
    $actionableAnalysis = Get-ClawLabConsistencyAnalysis -Questionnaire $questionnaire `
        -AutomatedDiagnostics $actionablePendingDiagnostics -DiagnosticId ([string]$questionnaire.DiagnosticId)
    Assert-ClawLabDiagnosticTest -Condition `
        ($actionableAnalysis.State -eq 'WARNING' -and
            'WINDOWS_RESTART_PENDING' -in @($actionableAnalysis.Findings.Code)) `
        -Message 'An actionable pending restart no longer raises the required warning.'

    $custom = Copy-ClawLabTestObject -Value $questionnaire
    $custom.WindowsOrigin.Type = 'OTHER'
    $custom.WindowsOrigin.SourceNameVersion = 'Microsoft ISO rebuilt with NTLite 2026.8'
    $custom.SystemModification.ModifiedAfterInstallation = 'YES'
    $custom.SystemModification.ExactTechnicalChangesKnown = 'YES'
    $custom.SystemModification.BuildToolNameAndVersion = 'NTLite 2026.8'
    $custom.SystemModification.PresetOrConfiguration = 'Exported preset hash TEST1234'
    $custom.SystemModification.TechnicalChangeDescription = 'Removed documented optional inbox applications and changed three explicitly listed service startup modes.'
    $custom.SystemModification.ChangeCategories = 'Optional packages and service startup modes'
    $custom.ThirdParty.Tools = @([pscustomobject]@{
            Key = 'NTLITE'
            Name = 'NTLite'
            Version = '2026.8'
            PresetOrConfiguration = 'Exported preset hash TEST1234'
            TechnicalChanges = 'Removed documented optional inbox applications and changed three explicitly listed service startup modes.'
        })
    $customDecision = Get-ClawLabTestDecision -Questionnaire $custom -Diagnostics $diagnostics
    Assert-ClawLabDiagnosticTest -Condition ($customDecision.Eligibility -eq 'DOCUMENTED_CUSTOM_WINDOWS_REVIEWABLE') `
        -Message "Documented custom Windows was classified as $($customDecision.Eligibility)."

    $undocumented = Copy-ClawLabTestObject -Value $custom
    $undocumented.SystemModification.ExactTechnicalChangesKnown = 'NO'
    $undocumented.SystemModification.TechnicalChangeDescription = 'Optimized performance.'
    $undocumented.ThirdParty.Tools = @()
    $undocumentedDecision = Get-ClawLabTestDecision -Questionnaire $undocumented -Diagnostics $diagnostics
    Assert-ClawLabDiagnosticTest -Condition ($undocumentedDecision.Eligibility -eq 'UNSUPPORTED_UNDOCUMENTED_CUSTOM_WINDOWS') `
        -Message "Undocumented custom Windows was classified as $($undocumentedDecision.Eligibility)."

    $incomplete = Copy-ClawLabTestObject -Value $questionnaire
    $incomplete.Incident.ProblemSummary = ''
    $incompleteDecision = Get-ClawLabTestDecision -Questionnaire $incomplete -Diagnostics $diagnostics
    Assert-ClawLabDiagnosticTest -Condition ($incompleteDecision.Eligibility -eq 'INCOMPLETE_QUESTIONNAIRE') `
        -Message "Incomplete questionnaire was classified as $($incompleteDecision.Eligibility)."

    $conflicting = Copy-ClawLabTestObject -Value $questionnaire
    $conflicting.ThirdParty.ConflictingVrrEdidToolsDisabled = 'NO'
    $conflictingDecision = Get-ClawLabTestDecision -Questionnaire $conflicting -Diagnostics $diagnostics
    Assert-ClawLabDiagnosticTest -Condition ($conflictingDecision.Eligibility -eq 'UNSUPPORTED_CONFLICTING_VRR_EDID_TOOL') `
        -Message "Conflicting VRR/EDID state was classified as $($conflictingDecision.Eligibility)."

    $partialDiagnostics = Copy-ClawLabTestObject -Value $diagnostics
    $partialDiagnostics.Graphics.Success = $false
    $partialDiagnostics.Graphics.Data = $null
    $partialDiagnostics.Graphics.Error = 'Synthetic read-only probe failure.'
    $partialDecision = Get-ClawLabTestDecision -Questionnaire $questionnaire -Diagnostics $partialDiagnostics
    Assert-ClawLabDiagnosticTest -Condition ($partialDecision.Eligibility -eq 'PARTIAL_DIAGNOSTIC') `
        -Message "Partial diagnostic was classified as $($partialDecision.Eligibility)."

    $privacyDecision = Get-ClawLabTestDecision -Questionnaire $questionnaire `
        -Diagnostics $diagnostics -PrivacyValid $false
    Assert-ClawLabDiagnosticTest -Condition ($privacyDecision.Eligibility -eq 'PRIVACY_VALIDATION_FAILED') `
        -Message "Privacy failure was classified as $($privacyDecision.Eligibility)."

    $deniedModification = Copy-ClawLabTestObject -Value $diagnostics
    $deniedModification.KnownThirdParty.Data.TargetedMatches = @([pscustomobject]@{
            Key = 'WINHANCE'
            Category = 'WINDOWS_MODIFICATION_TOOL'
            DisplayName = 'WinHance'
            Version = '1.0'
            DetectedBy = 'TARGETED_UNINSTALL_MATCH'
        })
    $deniedDecision = Get-ClawLabTestDecision -Questionnaire $questionnaire -Diagnostics $deniedModification
    Assert-ClawLabDiagnosticTest -Condition ($deniedDecision.Eligibility -eq 'UNSUPPORTED_UNDOCUMENTED_CUSTOM_WINDOWS') `
        -Message 'A denied targeted modification tool did not create an unsupported conflict.'

    $deniedAcl = Copy-ClawLabTestObject -Value $diagnostics
    $deniedAcl.RelevantAcl.Data[0].Access = @([pscustomobject]@{
            PrincipalClass = 'USERS'
            Rights = 'ReadAndExecute'
            Type = 'Deny'
            Inherited = $false
        })
    $aclAnalysis = Get-ClawLabConsistencyAnalysis -Questionnaire $questionnaire `
        -AutomatedDiagnostics $deniedAcl -DiagnosticId ([string]$questionnaire.DiagnosticId)
    Assert-ClawLabDiagnosticTest -Condition ($aclAnalysis.State -eq 'CONFLICT') `
        -Message 'An explicit ClawLab path deny ACL did not create a consistency conflict.'
    Assert-ClawLabDiagnosticTest -Condition ('CLAWLAB_PATH_EXPLICITLY_DENIED' -in @($aclAnalysis.Findings.Code)) `
        -Message 'The explicit ClawLab path deny finding is missing.'

    $nestedMonitor = Get-ClawLabNestedValue -Object $diagnostics `
        -Path @('Graphics', 'Data', 'Monitors', '0', 'ProductCode')
    Assert-ClawLabDiagnosticTest -Condition ($nestedMonitor -eq 'CSW0801') `
        -Message 'Nested list-index lookup failed.'

    $privacyContext = [pscustomobject]@{
        SchemaVersion = 1
        DiagnosticId = 'CLAWLAB-PRIVACY-TEST'
        MachineAlias = 'CLAW_8_AI_PLUS_1'
        UserAlias = 'USER_1'
        CurrentUserSidAlias = 'SID_CURRENT_USER'
        RawComputerName = 'VERYSECRETPC'
        RawUserName = 'alice'
        RawUserDomain = 'PERSONALDOMAIN'
        RawUserSid = 'S-1-5-21-111111111-222222222-333333333-1001'
        RawUserProfile = 'C:\Users\alice'
        RawLocalAppData = 'C:\Users\alice\AppData\Local'
        RawAppData = 'C:\Users\alice\AppData\Roaming'
        RawTemp = 'C:\Users\alice\AppData\Local\Temp'
        GuidAliases = @{}
        SidAliases = @{}
        PathRedactionCount = 0
        IdentityRedactionCount = 0
        PatternRedactionCount = 0
    }
    $sensitiveText = 'C:\Users\alice\Documents VERYSECRETPC PERSONALDOMAIN alice S-1-5-21-111111111-222222222-333333333-1001 01234567-89AB-CDEF-0123-456789ABCDEF alice@example.com 192.168.5.44 2001:db8::1 AA:BB:CC:DD:EE:FF ABCDE-FGHIJ-KLMNO-PQRST-UVWXY'
    $protectedText = Protect-ClawLabString -Value $sensitiveText -Context $privacyContext
    $privacyFindings = @(Test-ClawLabPrivacyText -Text $protectedText `
        -Context $privacyContext -SourceName 'protected.txt')
    Assert-ClawLabDiagnosticTest -Condition ($privacyFindings.Count -eq 0) `
        -Message ('Protected text failed privacy validation: ' + `
            ((@($privacyFindings | ForEach-Object { [string]$_.Code })) -join ', '))
    foreach ($forbidden in @(
            'VERYSECRETPC', 'PERSONALDOMAIN', 'C:\Users\alice', 'alice@example.com',
            '192.168.5.44', '2001:db8::1', 'AA:BB:CC:DD:EE:FF',
            'ABCDE-FGHIJ-KLMNO-PQRST-UVWXY'
        )) {
        Assert-ClawLabDiagnosticTest -Condition (-not $protectedText.Contains($forbidden)) `
            -Message "Privacy transformation retained a forbidden canary: $forbidden"
    }
    $protectedObject = Protect-ClawLabObject -InputObject ([pscustomobject]@{
            Password = 'secret-value'
            ProductKey = 'ABCDE-FGHIJ-KLMNO-PQRST-UVWXY'
            SerialNumber = 'PRIVATE-SERIAL'
            SafeValue = 'public-state'
        }) -Context $privacyContext
    Assert-ClawLabDiagnosticTest -Condition ($protectedObject.Password -eq '[EXCLUDED_BY_PRIVACY_POLICY]') `
        -Message 'Password property was not excluded.'
    Assert-ClawLabDiagnosticTest -Condition ($protectedObject.ProductKey -eq '[EXCLUDED_BY_PRIVACY_POLICY]') `
        -Message 'Product-key property was not excluded.'
    Assert-ClawLabDiagnosticTest -Condition ($protectedObject.SerialNumber -eq '[EXCLUDED_BY_PRIVACY_POLICY]') `
        -Message 'Serial-number property was not excluded.'

    $versionPrivacyObject = Protect-ClawLabObject -InputObject ([pscustomobject]@{
            Version = '3.0.0.0'
            DisplayVersion = '25.6.20.1'
            IpAddress = '192.168.1.1'
            SafeText = 'Diagnostic endpoint 192.168.1.1'
        }) -Context $privacyContext
    Assert-ClawLabDiagnosticTest -Condition `
        ($versionPrivacyObject.Version -eq 'VERSION_3_0_0_0' -and
            $versionPrivacyObject.DisplayVersion -eq 'VERSION_25_6_20_1') `
        -Message 'A dotted application version was lost as a false IPv4 match.'
    Assert-ClawLabDiagnosticTest -Condition `
        ($versionPrivacyObject.IpAddress -eq '[EXCLUDED_BY_PRIVACY_POLICY]' -and
            $versionPrivacyObject.SafeText -eq 'Diagnostic endpoint [IP_REDACTED]') `
        -Message 'Version preservation weakened real IP-address redaction.'
    $versionPrivacyJson = $versionPrivacyObject | ConvertTo-Json -Depth 4
    $versionPrivacyFindings = @(Test-ClawLabPrivacyText -Text $versionPrivacyJson `
        -Context $privacyContext -SourceName 'version-privacy.json')
    Assert-ClawLabDiagnosticTest -Condition ($versionPrivacyFindings.Count -eq 0) `
        -Message 'Version normalization failed the final privacy scan.'

    # A short OEM-style computer name must still be anonymized in an actual
    # identity field without corrupting stable MSI enums, labels or tool names.
    $shortComputerPrivacyContext = [pscustomobject]@{
        SchemaVersion = 1
        DiagnosticId = 'CLAWLAB-SHORT-COMPUTER-PRIVACY-TEST'
        MachineAlias = 'CLAW_8_AI_PLUS_1'
        UserAlias = 'USER_1'
        CurrentUserSidAlias = 'SID_CURRENT_USER'
        RawComputerName = 'MSI'
        RawUserName = 'privateaccount'
        RawUserDomain = 'LABDOMAIN'
        RawUserSid = 'S-1-5-21-444444444-555555555-666666666-1001'
        RawUserProfile = 'C:\Users\privateaccount'
        RawLocalAppData = 'C:\Users\privateaccount\AppData\Local'
        RawAppData = 'C:\Users\privateaccount\AppData\Roaming'
        RawTemp = 'C:\Users\privateaccount\AppData\Local\Temp'
        GuidAliases = @{}
        SidAliases = @{}
        PathRedactionCount = 0
        IdentityRedactionCount = 0
        PatternRedactionCount = 0
    }
    $shortComputerProtected = Protect-ClawLabObject -InputObject ([pscustomobject]@{
            ComputerName = 'MSI'
            UserName = 'privateaccount'
            WindowsOrigin = [pscustomobject]@{
                Type = 'MSI_FACTORY_PREINSTALLED'
                SourceNameVersion = 'MSI factory-preinstalled Windows image'
            }
            DetectedTool = [pscustomobject]@{
                Key = 'MSI_CENTER'
                Name = 'MSI Center'
            }
        }) -Context $shortComputerPrivacyContext
    Assert-ClawLabDiagnosticTest `
        -Condition ($shortComputerProtected.ComputerName -eq 'CLAW_8_AI_PLUS_1') `
        -Message 'A short OEM-style computer name was not anonymized in its identity field.'
    Assert-ClawLabDiagnosticTest `
        -Condition ($shortComputerProtected.UserName -eq 'USER_1') `
        -Message 'The explicit user-name field was not anonymized.'
    Assert-ClawLabDiagnosticTest `
        -Condition ($shortComputerProtected.WindowsOrigin.Type -eq 'MSI_FACTORY_PREINSTALLED') `
        -Message 'A stable MSI Windows-origin enum was corrupted by identity anonymization.'
    Assert-ClawLabDiagnosticTest `
        -Condition ($shortComputerProtected.WindowsOrigin.SourceNameVersion -eq 'MSI factory-preinstalled Windows image') `
        -Message 'The canonical MSI Windows-origin label was corrupted by identity anonymization.'
    Assert-ClawLabDiagnosticTest `
        -Condition ($shortComputerProtected.DetectedTool.Key -eq 'MSI_CENTER') `
        -Message 'The MSI Center tool key was corrupted by identity anonymization.'
    Assert-ClawLabDiagnosticTest `
        -Condition ($shortComputerProtected.DetectedTool.Name -eq 'MSI Center') `
        -Message 'The MSI Center tool name was corrupted by identity anonymization.'
    $shortComputerJson = $shortComputerProtected | ConvertTo-Json -Depth 8
    $shortComputerFindings = @(Test-ClawLabPrivacyText -Text $shortComputerJson `
        -Context $shortComputerPrivacyContext -SourceName 'short-computer.json')
    Assert-ClawLabDiagnosticTest -Condition ($shortComputerFindings.Count -eq 0) `
        -Message ('Short OEM computer-name regression failed privacy validation: ' + `
            ((@($shortComputerFindings | ForEach-Object { [string]$_.Code })) -join ', '))

    $rawFindings = @(Test-ClawLabPrivacyText -Text $sensitiveText `
        -Context $privacyContext -SourceName 'raw.txt')
    Assert-ClawLabDiagnosticTest -Condition ($rawFindings.Count -ge 7) `
        -Message 'The fail-closed privacy scan did not catch the raw canaries.'

    foreach ($scriptName in @(
            'ClawLab-Privacy.ps1',
            'ClawLab-System-Diagnostics.ps1',
            'ClawLab-Support-Policy.ps1',
            'ClawLab-Support-Diagnostic.ps1'
        )) {
        $scriptPath = Join-Path $runtimeRoot $scriptName
        $bytes = [IO.File]::ReadAllBytes($scriptPath)
        Assert-ClawLabDiagnosticTest -Condition (@($bytes | Where-Object { $_ -gt 0x7F }).Count -eq 0) `
            -Message "$scriptName is not code-page-independent ASCII."
        $text = [IO.File]::ReadAllText($scriptPath, [Text.Encoding]::UTF8)
        Assert-ClawLabDiagnosticTest -Condition ($text -notmatch '(?i)\b(Invoke-WebRequest|Invoke-RestMethod|Start-BitsTransfer|HttpClient|WebClient|curl|wget)\b') `
            -Message "$scriptName contains a forbidden network primitive."
    }

    $endToEndQuestionnaire = New-ClawLabTestQuestionnaire
    $endToEndDiagnostics = New-ClawLabTestDiagnostics
    $endToEndResult = Invoke-ClawLabFullSupportDiagnostic `
        -ProvidedQuestionnaire $endToEndQuestionnaire `
        -ProvidedAutomatedDiagnostics $endToEndDiagnostics
    Assert-ClawLabDiagnosticTest -Condition ($endToEndResult.Result -eq 'PASS_NO_ZIP') `
        -Message "Unexpected end-to-end result: $($endToEndResult.Result)"
    Assert-ClawLabDiagnosticTest -Condition ($endToEndResult.Eligibility -eq 'FULL_SUPPORT_ELIGIBLE') `
        -Message "Unexpected end-to-end eligibility: $($endToEndResult.Eligibility)"
    Assert-ClawLabDiagnosticTest -Condition ($null -eq $endToEndResult.Archive) `
        -Message 'SkipZip unexpectedly created an archive.'
    $expectedFiles = @(
        'ClawLab-Support-Summary.txt',
        'ClawLab-Support-Questionnaire.json',
        'ClawLab-Automated-Diagnostics.json',
        'ClawLab-Consistency-Analysis.json',
        'ClawLab-Privacy-Report.txt',
        'ClawLab-Privacy-Validation.json',
        'ClawLab-Diagnostic-Files.sha256.txt'
    )
    foreach ($name in $expectedFiles) {
        Assert-ClawLabDiagnosticTest -Condition (Test-Path -LiteralPath `
                (Join-Path $endToEndResult.OutputDirectory $name) -PathType Leaf) `
            -Message "End-to-end diagnostic output is missing $name."
    }
    $manifestPath = Join-Path $endToEndResult.OutputDirectory 'ClawLab-Diagnostic-Files.sha256.txt'
    $manifestLines = @(Get-Content -LiteralPath $manifestPath | Where-Object {
            -not [string]::IsNullOrWhiteSpace($_)
        })
    Assert-ClawLabDiagnosticTest -Condition ($manifestLines.Count -eq ($expectedFiles.Count - 1)) `
        -Message 'The diagnostic SHA-256 manifest has an unexpected entry count.'
    foreach ($manifestLine in $manifestLines) {
        $manifestMatch = [regex]::Match($manifestLine, '^([A-F0-9]{64})  (.+)$')
        Assert-ClawLabDiagnosticTest -Condition $manifestMatch.Success `
            -Message "Invalid diagnostic manifest line: $manifestLine"
        $manifestFile = Join-Path $endToEndResult.OutputDirectory $manifestMatch.Groups[2].Value
        Assert-ClawLabDiagnosticTest -Condition (Test-Path -LiteralPath $manifestFile -PathType Leaf) `
            -Message "Diagnostic manifest payload is missing: $manifestFile"
        $actualHash = Get-ClawLabSha256HexFromFile -LiteralPath $manifestFile
        Assert-ClawLabDiagnosticTest -Condition ($actualHash -ceq $manifestMatch.Groups[1].Value) `
            -Message "Diagnostic manifest hash mismatch: $manifestFile"
    }
    $archiveTestPath = "$($endToEndResult.OutputDirectory).zip"
    New-ClawLabDiagnosticArchive -SourceDirectory $endToEndResult.OutputDirectory `
        -ArchivePath $archiveTestPath
    Assert-ClawLabDiagnosticTest -Condition (Test-Path -LiteralPath $archiveTestPath -PathType Leaf) `
        -Message 'The diagnostic archive helper did not create its ZIP.'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($archiveTestPath)
    try {
        $archiveFiles = @($archive.Entries | Where-Object {
                -not [string]::IsNullOrWhiteSpace($_.Name)
            })
        Assert-ClawLabDiagnosticTest -Condition ($archiveFiles.Count -eq $expectedFiles.Count) `
            -Message 'The diagnostic ZIP has an unexpected file count.'
        foreach ($expectedName in $expectedFiles) {
            Assert-ClawLabDiagnosticTest -Condition ($expectedName -in @($archiveFiles.FullName)) `
                -Message "The diagnostic ZIP is missing $expectedName."
        }
    }
    finally {
        $archive.Dispose()
    }
    $privacyValidation = Get-Content -LiteralPath `
        (Join-Path $endToEndResult.OutputDirectory 'ClawLab-Privacy-Validation.json') `
        -Raw | ConvertFrom-Json
    Assert-ClawLabDiagnosticTest -Condition ([bool]$privacyValidation.Passed) `
        -Message 'The end-to-end output did not pass its privacy validation.'
    $summaryText = [IO.File]::ReadAllText(
        (Join-Path $endToEndResult.OutputDirectory 'ClawLab-Support-Summary.txt'),
        [Text.Encoding]::UTF8
    )
    Assert-ClawLabDiagnosticTest -Condition $summaryText.Contains('Machine alias: CLAW_8_AI_PLUS_1') `
        -Message 'The end-to-end support summary has the wrong anonymous PC name.'

    Write-Host 'PASS: ClawLab 3.0 support diagnostic, policy and privacy regression suite.' -ForegroundColor Green
}
finally {
    if (Test-Path -LiteralPath $resolvedTestRoot -PathType Container) {
        $confirmedRoot = [IO.Path]::GetFullPath($resolvedTestRoot)
        if (-not $confirmedRoot.StartsWith($resolvedTemp, [StringComparison]::OrdinalIgnoreCase) -or
            -not (Split-Path -Leaf $confirmedRoot).StartsWith('ClawLab-Support-Diagnostic-Test-', [StringComparison]::Ordinal)) {
            throw 'Refusing to remove an unverified test directory.'
        }
        Remove-Item -LiteralPath $confirmedRoot -Recurse -Force
    }
}
