[CmdletBinding()]
param(
    [AllowNull()][AllowEmptyString()][string]$Language,
    [AllowNull()][AllowEmptyString()][string]$OutputRoot,
    [switch]$LibraryOnly,
    [switch]$NonInteractive,
    [AllowNull()][object]$QuestionnaireInput,
    [AllowNull()][object]$AutomatedDiagnosticsInput,
    [switch]$SkipZip
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$script:DiagnosticVersion = '3.0.0'
$script:PackageRoot = $PSScriptRoot
$script:LocalizationPath = Join-Path $PSScriptRoot 'ClawLab-Localization.ps1'
$script:PrivacyPath = Join-Path $PSScriptRoot 'ClawLab-Privacy.ps1'
$script:SystemDiagnosticPath = Join-Path $PSScriptRoot 'ClawLab-System-Diagnostics.ps1'
$script:SupportPolicyPath = Join-Path $PSScriptRoot 'ClawLab-Support-Policy.ps1'
$script:SelectedLanguage = $null

foreach ($required in @(
        $script:LocalizationPath,
        $script:PrivacyPath,
        $script:SystemDiagnosticPath,
        $script:SupportPolicyPath
    )) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required full-diagnostic component is missing: $required"
    }
    . $required
}

function Get-SupportDiagnosticText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Key,
        [AllowNull()][object[]]$Arguments
    )

    return Get-ClawLabString -Key $Key -Arguments $Arguments -Language $script:SelectedLanguage
}

function Write-SupportDiagnosticText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Key,
        [AllowNull()][object[]]$Arguments,
        [ConsoleColor]$ForegroundColor = [Console]::ForegroundColor
    )

    Write-Host (Get-SupportDiagnosticText -Key $Key -Arguments $Arguments) `
        -ForegroundColor $ForegroundColor
}

function Test-SupportDiagnosticImmediateKeyInput {
    [CmdletBinding()]
    param()

    try {
        if (-not [Environment]::UserInteractive) { return $false }
        if ([Console]::IsInputRedirected) { return $false }
        if ($Host.Name -eq 'Windows PowerShell ISE Host') { return $false }
        $null = $Host.UI.RawUI
        return $true
    }
    catch {
        return $false
    }
}

function Read-SupportDiagnosticSingleChoice {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Prompt,
        [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string[]]$ValidKeys
    )

    if ($NonInteractive) { throw 'Interactive questionnaire input is required.' }
    $normalizedKeys = @($ValidKeys | ForEach-Object {
            ([string]$_).Trim().ToUpperInvariant()
        } | Where-Object { $_.Length -eq 1 } | Select-Object -Unique)
    if ($normalizedKeys.Count -eq 0) {
        throw 'At least one single-character choice key is required.'
    }

    while ($true) {
        $answer = ''
        if (Test-SupportDiagnosticImmediateKeyInput) {
            Write-Host ($Prompt + ' ') -NoNewline
            try {
                $keyInfo = [Console]::ReadKey($true)
                $answer = [string]$keyInfo.KeyChar
                if ($answer.Length -eq 1 -and -not [char]::IsControl($answer[0])) {
                    Write-Host $answer
                }
                else {
                    Write-Host
                }
            }
            catch {
                # Hosts without a usable console can still complete the questionnaire.
                Write-Host
                $answer = [string](Read-Host $Prompt)
            }
        }
        else {
            $answer = [string](Read-Host $Prompt)
        }

        $normalizedAnswer = $answer.Trim().ToUpperInvariant()
        if ($normalizedAnswer.Length -eq 1 -and $normalizedAnswer -in $normalizedKeys) {
            return $normalizedAnswer
        }
        Write-SupportDiagnosticText -Key 'diag_choice_invalid' -ForegroundColor Yellow
    }
}

function Read-SupportDiagnosticYesNoUnknown {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$QuestionKey,
        [switch]$NoUnknown
    )

    if ($NonInteractive) { throw 'Interactive questionnaire input is required.' }
    $yes = Get-SupportDiagnosticText -Key 'common_yes'
    $no = Get-SupportDiagnosticText -Key 'common_no'
    $unknown = Get-SupportDiagnosticText -Key 'common_unknown'
    while ($true) {
        $options = if ($NoUnknown) { "1=$yes, 2=$no" } else { "1=$yes, 2=$no, 3=$unknown" }
        $validKeys = if ($NoUnknown) { @('1', '2') } else { @('1', '2', '3') }
        $answer = Read-SupportDiagnosticSingleChoice `
            -Prompt ('{0} [{1}]' -f (Get-SupportDiagnosticText -Key $QuestionKey), $options) `
            -ValidKeys $validKeys
        switch (([string]$answer).Trim()) {
            '1' { return 'YES' }
            '2' { return 'NO' }
            '3' { if (-not $NoUnknown) { return 'UNKNOWN' } }
        }
    }
}

function Read-SupportDiagnosticRequiredText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$QuestionKey,
        [AllowNull()][object[]]$Arguments,
        [ValidateRange(1, 4096)][int]$MinimumLength = 1
    )

    if ($NonInteractive) { throw 'Interactive questionnaire input is required.' }
    while ($true) {
        $value = [string](Read-Host (Get-SupportDiagnosticText -Key $QuestionKey -Arguments $Arguments))
        $normalized = ([regex]::Replace($value.Trim(), '\s+', ' '))
        if ($normalized.Length -ge $MinimumLength) { return $normalized }
        Write-SupportDiagnosticText -Key 'diag_input_required' -ForegroundColor Yellow
    }
}

function Read-SupportDiagnosticOptionalText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$QuestionKey,
        [AllowNull()][object[]]$Arguments
    )

    if ($NonInteractive) { throw 'Interactive questionnaire input is required.' }
    $value = [string](Read-Host (Get-SupportDiagnosticText -Key $QuestionKey -Arguments $Arguments))
    return ([regex]::Replace($value.Trim(), '\s+', ' '))
}

function Read-SupportDiagnosticOrigin {
    [CmdletBinding()]
    param()

    if ($NonInteractive) { throw 'Interactive questionnaire input is required.' }
    while ($true) {
        Write-SupportDiagnosticText -Key 'diag_origin_prompt' -ForegroundColor Cyan
        $answer = Read-SupportDiagnosticSingleChoice -Prompt '>' -ValidKeys @('1', '2', '3', '4', '5')
        switch ($answer) {
            '1' { return 'MICROSOFT_OFFICIAL_ISO' }
            '2' { return 'MSI_FACTORY_PREINSTALLED' }
            '3' { return 'MSI_OFFICIAL_RECOVERY' }
            '4' { return 'OTHER' }
            '5' { return 'UNKNOWN' }
        }
    }
}

function Get-SupportDiagnosticToolDefinitions {
    [CmdletBinding()]
    param()

    return @(
        [pscustomobject]@{ Number = 1; Key = 'CRU'; Name = 'CRU / Custom Resolution Utility' },
        [pscustomobject]@{ Number = 2; Key = 'WINHANCE'; Name = 'WinHance' },
        [pscustomobject]@{ Number = 3; Key = 'OOSU10'; Name = 'O&O ShutUp10++' },
        [pscustomobject]@{ Number = 4; Key = 'NTLITE'; Name = 'NTLite' },
        [pscustomobject]@{ Number = 5; Key = 'TINY11'; Name = 'Tiny11' },
        [pscustomobject]@{ Number = 6; Key = 'ATLASOS'; Name = 'AtlasOS' },
        [pscustomobject]@{ Number = 7; Key = 'REVIOS'; Name = 'ReviOS' },
        [pscustomobject]@{ Number = 8; Key = 'AME'; Name = 'AME Wizard / Ameliorated' },
        [pscustomobject]@{ Number = 9; Key = 'MSMG'; Name = 'MSMG Toolkit' },
        [pscustomobject]@{ Number = 10; Key = 'WINUTIL'; Name = 'Chris Titus WinUtil' },
        [pscustomobject]@{ Number = 11; Key = 'DEBLOAT_SCRIPT'; Name = 'Other debloat or privacy script' },
        [pscustomobject]@{ Number = 12; Key = 'VRR_EDID_TOOL'; Name = 'Other VRR or EDID tool' },
        [pscustomobject]@{ Number = 13; Key = 'CLAWTWEAKS'; Name = 'ClawTweaks' },
        [pscustomobject]@{ Number = 14; Key = 'OTHER'; Name = 'Other system-modification tool' }
    )
}

function Read-SupportDiagnosticTools {
    [CmdletBinding()]
    param()

    if ($NonInteractive) { throw 'Interactive questionnaire input is required.' }
    $definitions = @(Get-SupportDiagnosticToolDefinitions)
    Write-SupportDiagnosticText -Key 'diag_tools_prompt' -ForegroundColor Cyan
    foreach ($definition in $definitions) {
        Write-Host ('  {0}. {1}' -f $definition.Number, $definition.Name)
    }
    Write-Host ('  0. {0}' -f (Get-SupportDiagnosticText -Key 'common_none'))
    while ($true) {
        $answer = [string](Read-Host '>')
        if ($answer.Trim() -eq '0') { return @() }
        $numbers = @($answer -split '[,; ]+' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        $valid = $numbers.Count -gt 0
        $selected = @()
        foreach ($textNumber in $numbers) {
            $number = 0
            if (-not [int]::TryParse($textNumber, [ref]$number)) { $valid = $false; break }
            $definition = @($definitions | Where-Object Number -eq $number)
            if ($definition.Count -ne 1) { $valid = $false; break }
            $selected += $definition[0]
        }
        if (-not $valid) {
            Write-SupportDiagnosticText -Key 'diag_choice_invalid' -ForegroundColor Yellow
            continue
        }

        $records = @()
        foreach ($definition in @($selected | Sort-Object Number -Unique)) {
            $name = [string]$definition.Name
            if ([string]$definition.Key -eq 'OTHER') {
                $name = Read-SupportDiagnosticRequiredText -QuestionKey 'diag_other_tool_name_prompt'
            }
            $records += [pscustomobject][ordered]@{
                Key = [string]$definition.Key
                Name = $name
                Version = Read-SupportDiagnosticRequiredText `
                    -QuestionKey 'diag_tool_version_prompt' -Arguments @($name)
                PresetOrConfiguration = Read-SupportDiagnosticRequiredText `
                    -QuestionKey 'diag_tool_preset_prompt' -Arguments @($name)
                TechnicalChanges = Read-SupportDiagnosticRequiredText `
                    -QuestionKey 'diag_tool_changes_prompt' -Arguments @($name) -MinimumLength 20
            }
        }
        return $records
    }
}

function Read-ClawLabSupportQuestionnaire {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$DiagnosticId)

    Write-SupportDiagnosticText -Key 'support_diag_title' -ForegroundColor Cyan
    Write-SupportDiagnosticText -Key 'support_diag_privacy_intro' -ForegroundColor Yellow
    Write-Host 'PC_NAME -> CLAW_<MODEL>_1 | USER_NAME -> USER_1 | USER_PATH -> %USERPROFILE% | no telemetry or automatic upload.' `
        -ForegroundColor DarkGray
    Write-SupportDiagnosticText -Key 'diag_personal_data_warning' -ForegroundColor Yellow
    $privacyAccepted = Read-SupportDiagnosticYesNoUnknown `
        -QuestionKey 'support_diag_privacy_accept' -NoUnknown
    if ($privacyAccepted -ne 'YES') { throw 'CLAWLAB_PRIVACY_NOTICE_DECLINED' }
    $noPersonalData = Read-SupportDiagnosticYesNoUnknown `
        -QuestionKey 'support_diag_no_personal_data' -NoUnknown
    if ($noPersonalData -ne 'YES') { throw 'CLAWLAB_PERSONAL_DATA_CONFIRMATION_DECLINED' }

    Write-SupportDiagnosticText -Key 'support_policy_title' -ForegroundColor Cyan
    Write-SupportDiagnosticText -Key 'support_policy_warning' -ForegroundColor Yellow
    $policyAccepted = Read-SupportDiagnosticYesNoUnknown `
        -QuestionKey 'support_policy_question' -NoUnknown
    if ($policyAccepted -ne 'YES') {
        Write-SupportDiagnosticText -Key 'support_policy_unsupported_warning' `
            -ForegroundColor Yellow
    }

    $caseLabel = ''
    while ($true) {
        $caseLabel = Read-SupportDiagnosticOptionalText -QuestionKey 'diag_case_label_prompt'
        if (Test-ClawLabCaseLabel -Value $caseLabel) { break }
        Write-SupportDiagnosticText -Key 'diag_case_label_invalid' -ForegroundColor Yellow
    }

    $origin = Read-SupportDiagnosticOrigin
    $originSource = switch ($origin) {
        'MICROSOFT_OFFICIAL_ISO' { 'Official Microsoft Windows ISO' }
        'MSI_FACTORY_PREINSTALLED' { 'MSI factory-preinstalled Windows image' }
        'MSI_OFFICIAL_RECOVERY' { 'Official MSI recovery image' }
        'OTHER' { Read-SupportDiagnosticRequiredText -QuestionKey 'diag_origin_source_prompt' }
        default { 'UNKNOWN' }
    }
    $modified = Read-SupportDiagnosticYesNoUnknown -QuestionKey 'diag_modified_prompt'
    $customOrigin = $origin -eq 'OTHER'
    $requiresTechnicalDocumentation = ($customOrigin -or $modified -eq 'YES')
    $exactKnown = if ($requiresTechnicalDocumentation) {
        Read-SupportDiagnosticYesNoUnknown -QuestionKey 'diag_exact_changes_prompt'
    }
    elseif ($modified -eq 'NO' -and $origin -ne 'UNKNOWN') {
        'NOT_APPLICABLE'
    }
    else {
        'UNKNOWN'
    }

    $buildTool = if ($requiresTechnicalDocumentation) { 'UNKNOWN_NOT_DOCUMENTED' } else { 'NOT_APPLICABLE' }
    $preset = if ($requiresTechnicalDocumentation) { 'UNKNOWN_NOT_DOCUMENTED' } else { 'NOT_APPLICABLE' }
    $technicalDescription = if ($requiresTechnicalDocumentation) {
        'Exact technical changes were not declared as known.'
    }
    else {
        'No post-install system modification declared.'
    }
    $changeCategories = if ($requiresTechnicalDocumentation) { 'UNKNOWN_NOT_DOCUMENTED' } else { 'NONE_DECLARED' }
    if ($requiresTechnicalDocumentation -and $exactKnown -eq 'YES') {
        $buildTool = Read-SupportDiagnosticRequiredText -QuestionKey 'diag_build_tool_prompt'
        $preset = Read-SupportDiagnosticRequiredText -QuestionKey 'diag_preset_prompt'
        $technicalDescription = Read-SupportDiagnosticRequiredText `
            -QuestionKey 'diag_technical_changes_prompt' -MinimumLength 40
        $changeCategories = Read-SupportDiagnosticRequiredText `
            -QuestionKey 'diag_change_categories_prompt' -MinimumLength 10
    }

    $tools = @(Read-SupportDiagnosticTools)
    $selectedToolKeys = @($tools | ForEach-Object { [string]$_.Key })
    # The preceding list explicitly asks for every tool ever used on this
    # Windows installation. Treat it as the single source of truth instead of
    # asking the same CRU-history question a second time.
    $cruEver = if ('CRU' -in $selectedToolKeys) { 'YES' } else { 'NO' }
    $cruReset = 'NOT_APPLICABLE'
    if ($cruEver -eq 'YES') {
        $cruReset = Read-SupportDiagnosticYesNoUnknown -QuestionKey 'diag_cru_reset_prompt'
    }
    $potentialVrrConflictDeclared = (
        $cruEver -ne 'NO' -or
        @($selectedToolKeys | Where-Object { $_ -in @('CRU', 'VRR_EDID_TOOL', 'OTHER') }).Count -gt 0
    )
    $conflictsDisabled = if ($potentialVrrConflictDeclared) {
        Read-SupportDiagnosticYesNoUnknown -QuestionKey 'diag_conflicts_disabled_prompt' -NoUnknown
    }
    else {
        'YES'
    }

    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticToolVersion = $script:DiagnosticVersion
        DiagnosticId = $DiagnosticId
        CaseLabel = $caseLabel
        CompletedAt = (Get-Date).ToString('o')
        Privacy = [ordered]@{
            PrivacyNoticeAccepted = $privacyAccepted
            NoPersonalDataConfirmed = $noPersonalData
            OfflineOnlyAcknowledged = 'YES'
        }
        SupportPolicy = [ordered]@{
            PolicyAccepted = $policyAccepted
            ModifiedWindowsSupportIsConditional = 'YES'
        }
        WindowsOrigin = [ordered]@{
            Type = $origin
            SourceNameVersion = $originSource
        }
        SystemModification = [ordered]@{
            ModifiedAfterInstallation = $modified
            ExactTechnicalChangesKnown = $exactKnown
            BuildToolNameAndVersion = $buildTool
            PresetOrConfiguration = $preset
            TechnicalChangeDescription = $technicalDescription
            ChangeCategories = $changeCategories
        }
        ThirdParty = [ordered]@{
            Tools = @($tools)
            CruEverUsed = $cruEver
            CruResetAllThenRestart = $cruReset
            ConflictingVrrEdidToolsDisabled = $conflictsDisabled
        }
        Incident = [ordered]@{
            TargetProfile = Read-SupportDiagnosticRequiredText -QuestionKey 'diag_target_profile_prompt'
            ProblemSummary = Read-SupportDiagnosticRequiredText `
                -QuestionKey 'diag_problem_prompt' -MinimumLength 10
            StepsToReproduce = Read-SupportDiagnosticRequiredText `
                -QuestionKey 'diag_steps_prompt' -MinimumLength 10
            IntelDriverUpdated = Read-SupportDiagnosticYesNoUnknown `
                -QuestionKey 'diag_driver_updated_prompt'
            RestartedAfterLastChange = Read-SupportDiagnosticYesNoUnknown `
                -QuestionKey 'diag_restarted_prompt'
            ActionsAlreadyTried = Read-SupportDiagnosticRequiredText `
                -QuestionKey 'diag_actions_prompt' -MinimumLength 4
        }
    }
}

function Write-ClawLabUtf8File {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$LiteralPath,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$Text
    )

    $parent = Split-Path -Parent $LiteralPath
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        [IO.Directory]::CreateDirectory($parent) | Out-Null
    }
    [IO.File]::WriteAllText($LiteralPath, $Text, [Text.UTF8Encoding]::new($false))
}

function ConvertTo-ClawLabDiagnosticJson {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Value)

    return $Value | ConvertTo-Json -Depth 24
}

function Get-ClawLabPrivacyReportText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Manifest,
        [Parameter(Mandatory = $true)][string]$DiagnosticId,
        [Parameter(Mandatory = $true)][string]$CaseLabel
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    $lines.Add('ClawLab privacy report')
    $lines.Add('======================')
    $lines.Add("Diagnostic ID: $DiagnosticId")
    $lines.Add("Case label: $(if ([string]::IsNullOrWhiteSpace($CaseLabel)) { 'NONE' } else { $CaseLabel })")
    $lines.Add("Machine alias: $($Manifest.MachineAlias)")
    $lines.Add('')
    $lines.Add('ClawLab generated this package locally and performed no network access, telemetry or automatic upload.')
    $lines.Add('The user must inspect and share the ZIP manually.')
    $lines.Add('')
    $lines.Add('Collected categories:')
    foreach ($item in $Manifest.CollectedCategories) { $lines.Add("- $item") }
    $lines.Add('')
    $lines.Add('Explicitly excluded categories:')
    foreach ($item in $Manifest.ExcludedCategories) { $lines.Add("- $item") }
    $lines.Add('')
    $lines.Add('Anonymization process:')
    foreach ($item in $Manifest.Transformations) { $lines.Add("- $item") }
    $lines.Add('')
    $lines.Add('Raw autounattend.xml and answer files are never included. Only questionnaire declarations and whitelisted read-only state are exported.')
    $lines.Add('A fail-closed privacy scan must pass before the ZIP can be created.')
    return $lines -join "`r`n"
}

function Get-ClawLabSupportSummaryText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][object]$Eligibility,
        [Parameter(Mandatory = $true)][object]$Consistency,
        [Parameter(Mandatory = $true)][object]$Questionnaire,
        [Parameter(Mandatory = $true)][object]$PrivacyManifest
    )

    $caseLabel = [string]$Questionnaire.CaseLabel
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $lines.Add('ClawLab full support diagnostic')
    $lines.Add('===============================')
    $lines.Add("Diagnostic ID: $($Eligibility.DiagnosticId)")
    $lines.Add("Case label: $(if ([string]::IsNullOrWhiteSpace($caseLabel)) { 'NONE' } else { $caseLabel })")
    $lines.Add("Machine alias: $($PrivacyManifest.MachineAlias)")
    $lines.Add("Diagnostic tool: $($script:DiagnosticVersion)")
    $lines.Add("Support eligibility: $($Eligibility.Eligibility)")
    $lines.Add("Consistency state: $($Consistency.State)")
    $lines.Add('')
    $lines.Add('Reasons:')
    foreach ($reason in $Eligibility.Reasons) { $lines.Add("- $reason") }
    $lines.Add('')
    $lines.Add('Recommended actions:')
    foreach ($action in $Eligibility.RecommendedActions) { $lines.Add("- $action") }
    $lines.Add('')
    $lines.Add('Privacy: offline-only, no telemetry, no automatic upload, fail-closed leak scan.')
    $lines.Add('Share the generated ZIP only after reviewing every included file.')
    return $lines -join "`r`n"
}

function Write-ClawLabHashManifest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Directory,
        [Parameter(Mandatory = $true)][string]$ManifestPath
    )

    $lines = @(
        Get-ChildItem -LiteralPath $Directory -File |
            Where-Object { $_.FullName -ne $ManifestPath } |
            Sort-Object Name |
            ForEach-Object {
                '{0}  {1}' -f (Get-ClawLabSha256HexFromFile -LiteralPath $_.FullName), $_.Name
            }
    )
    Write-ClawLabUtf8File -LiteralPath $ManifestPath -Text ($lines -join "`r`n")
}

function Test-ClawLabOutputDirectoryPrivacy {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Directory,
        [Parameter(Mandatory = $true)][object]$Context
    )

    $findings = @()
    foreach ($file in @(Get-ChildItem -LiteralPath $Directory -File | Sort-Object Name)) {
        $text = [IO.File]::ReadAllText($file.FullName, [Text.Encoding]::UTF8)
        $findings += @(Test-ClawLabPrivacyText -Text $text -Context $Context -SourceName $file.Name)
    }
    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticId = [string]$Context.DiagnosticId
        Passed = ($findings.Count -eq 0)
        FindingCount = $findings.Count
        Findings = @($findings)
        ScannedFiles = @(Get-ChildItem -LiteralPath $Directory -File | Sort-Object Name | ForEach-Object Name)
    }
}

function New-ClawLabDiagnosticArchive {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$SourceDirectory,
        [Parameter(Mandatory = $true)][string]$ArchivePath
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    if (Test-Path -LiteralPath $ArchivePath -PathType Leaf) {
        throw "Refusing to overwrite an existing diagnostic archive: $ArchivePath"
    }
    [IO.Compression.ZipFile]::CreateFromDirectory(
        $SourceDirectory,
        $ArchivePath,
        [IO.Compression.CompressionLevel]::Optimal,
        $false
    )
}

function Invoke-ClawLabFullSupportDiagnostic {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$ProvidedQuestionnaire,
        [AllowNull()][object]$ProvidedAutomatedDiagnostics
    )

    $diagnosticId = New-ClawLabDiagnosticId
    $questionnaire = if ($null -ne $ProvidedQuestionnaire) {
        $ProvidedQuestionnaire
    }
    else {
        Read-ClawLabSupportQuestionnaire -DiagnosticId $diagnosticId
    }
    if ('DiagnosticId' -in $questionnaire.PSObject.Properties.Name) {
        $diagnosticId = [string]$questionnaire.DiagnosticId
    }

    Write-SupportDiagnosticText -Key 'diag_collection_started' -ForegroundColor Cyan
    $automated = if ($null -ne $ProvidedAutomatedDiagnostics) {
        $ProvidedAutomatedDiagnostics
    }
    else {
        Get-ClawLabAutomatedDiagnostics -PackageRoot $script:PackageRoot -DiagnosticId $diagnosticId
    }

    $systemModel = [string](Get-ClawLabNestedValue -Object $automated `
        -Path @('Windows', 'Data', 'Model') -Default '')
    $panelKey = [string](Get-ClawLabNestedValue -Object $automated `
        -Path @('ClawLab', 'Data', 'Vrr', 'Data', 'PanelId') -Default '')
    if ([string]::IsNullOrWhiteSpace($panelKey)) {
        $panelKey = [string](Get-ClawLabNestedValue -Object $automated `
            -Path @('Graphics', 'Data', 'Monitors', '0', 'ProductCode') -Default '')
    }
    $privacyContext = New-ClawLabPrivacyContext -DiagnosticId $diagnosticId `
        -SystemModel $systemModel -PanelKey $panelKey

    $safeQuestionnaire = Protect-ClawLabObject -InputObject $questionnaire -Context $privacyContext
    $safeAutomated = Protect-ClawLabObject -InputObject $automated -Context $privacyContext
    $consistency = Get-ClawLabConsistencyAnalysis -Questionnaire $safeQuestionnaire `
        -AutomatedDiagnostics $safeAutomated -DiagnosticId $diagnosticId
    $safeConsistency = Protect-ClawLabObject -InputObject $consistency -Context $privacyContext

    $initialEligibility = Get-ClawLabSupportEligibility -Questionnaire $safeQuestionnaire `
        -AutomatedDiagnostics $safeAutomated -ConsistencyAnalysis $safeConsistency `
        -PrivacyValid $true -DiagnosticId $diagnosticId
    $privacyManifest = Get-ClawLabPrivacyManifest -Context $privacyContext

    $resolvedOutputRoot = $OutputRoot
    if ([string]::IsNullOrWhiteSpace($resolvedOutputRoot)) {
        $desktop = [Environment]::GetFolderPath('Desktop')
        if ([string]::IsNullOrWhiteSpace($desktop) -or
            -not (Test-Path -LiteralPath $desktop -PathType Container)) {
            $desktop = [Environment]::GetFolderPath('MyDocuments')
        }
        $resolvedOutputRoot = Join-Path $desktop 'ClawLab-Support-Diagnostics'
    }
    $resolvedOutputRoot = [IO.Path]::GetFullPath($resolvedOutputRoot)
    if (-not (Test-Path -LiteralPath $resolvedOutputRoot -PathType Container)) {
        [IO.Directory]::CreateDirectory($resolvedOutputRoot) | Out-Null
    }
    $caseLabel = [string]$safeQuestionnaire.CaseLabel
    $folderName = if ([string]::IsNullOrWhiteSpace($caseLabel)) {
        $diagnosticId
    }
    else {
        '{0}-{1}' -f $diagnosticId, $caseLabel
    }
    $outputDirectory = Join-Path $resolvedOutputRoot $folderName
    if (Test-Path -LiteralPath $outputDirectory) {
        throw "Refusing to overwrite an existing diagnostic directory: $outputDirectory"
    }
    [IO.Directory]::CreateDirectory($outputDirectory) | Out-Null

    $questionnairePath = Join-Path $outputDirectory 'ClawLab-Support-Questionnaire.json'
    $automatedPath = Join-Path $outputDirectory 'ClawLab-Automated-Diagnostics.json'
    $consistencyPath = Join-Path $outputDirectory 'ClawLab-Consistency-Analysis.json'
    $summaryPath = Join-Path $outputDirectory 'ClawLab-Support-Summary.txt'
    $privacyPath = Join-Path $outputDirectory 'ClawLab-Privacy-Report.txt'
    $privacyValidationPath = Join-Path $outputDirectory 'ClawLab-Privacy-Validation.json'
    $hashPath = Join-Path $outputDirectory 'ClawLab-Diagnostic-Files.sha256.txt'

    Write-ClawLabUtf8File -LiteralPath $questionnairePath `
        -Text (ConvertTo-ClawLabDiagnosticJson -Value $safeQuestionnaire)
    Write-ClawLabUtf8File -LiteralPath $automatedPath `
        -Text (ConvertTo-ClawLabDiagnosticJson -Value $safeAutomated)
    Write-ClawLabUtf8File -LiteralPath $consistencyPath `
        -Text (ConvertTo-ClawLabDiagnosticJson -Value $safeConsistency)
    Write-ClawLabUtf8File -LiteralPath $privacyPath `
        -Text (Get-ClawLabPrivacyReportText -Manifest $privacyManifest `
            -DiagnosticId $diagnosticId -CaseLabel $caseLabel)
    Write-ClawLabUtf8File -LiteralPath $summaryPath `
        -Text (Get-ClawLabSupportSummaryText -Eligibility $initialEligibility `
            -Consistency $safeConsistency -Questionnaire $safeQuestionnaire `
            -PrivacyManifest $privacyManifest)

    $privacyValidation = Test-ClawLabOutputDirectoryPrivacy `
        -Directory $outputDirectory -Context $privacyContext
    $finalEligibility = Get-ClawLabSupportEligibility -Questionnaire $safeQuestionnaire `
        -AutomatedDiagnostics $safeAutomated -ConsistencyAnalysis $safeConsistency `
        -PrivacyValid ([bool]$privacyValidation.Passed) -DiagnosticId $diagnosticId
    if ([string]$finalEligibility.Eligibility -ne [string]$initialEligibility.Eligibility) {
        Write-ClawLabUtf8File -LiteralPath $summaryPath `
            -Text (Get-ClawLabSupportSummaryText -Eligibility $finalEligibility `
                -Consistency $safeConsistency -Questionnaire $safeQuestionnaire `
                -PrivacyManifest $privacyManifest)
        $privacyValidation = Test-ClawLabOutputDirectoryPrivacy `
            -Directory $outputDirectory -Context $privacyContext
    }
    Write-ClawLabUtf8File -LiteralPath $privacyValidationPath `
        -Text (ConvertTo-ClawLabDiagnosticJson -Value $privacyValidation)
    Write-ClawLabHashManifest -Directory $outputDirectory -ManifestPath $hashPath

    $finalScan = Test-ClawLabOutputDirectoryPrivacy -Directory $outputDirectory `
        -Context $privacyContext
    if (-not [bool]$finalScan.Passed) {
        Write-SupportDiagnosticText -Key 'diag_privacy_failed' -ForegroundColor Red
        Write-Host $outputDirectory -ForegroundColor Yellow
        return [pscustomobject]@{
            Result = 'PRIVACY_VALIDATION_FAILED'
            ExitCode = 41
            DiagnosticId = $diagnosticId
            OutputDirectory = $outputDirectory
            Archive = $null
            Eligibility = 'PRIVACY_VALIDATION_FAILED'
        }
    }

    Write-SupportDiagnosticText -Key 'diag_preview_title' -ForegroundColor Cyan
    Write-SupportDiagnosticText -Key 'diag_support_eligibility' `
        -Arguments @([string]$finalEligibility.Eligibility) -ForegroundColor Green
    Write-SupportDiagnosticText -Key 'diag_output_folder' `
        -Arguments @($outputDirectory) -ForegroundColor Cyan
    foreach ($file in @(Get-ChildItem -LiteralPath $outputDirectory -File | Sort-Object Name)) {
        Write-Host ('  - {0}' -f $file.Name)
    }

    if ($SkipZip) {
        return [pscustomobject]@{
            Result = 'PASS_NO_ZIP'
            ExitCode = 0
            DiagnosticId = $diagnosticId
            OutputDirectory = $outputDirectory
            Archive = $null
            Eligibility = [string]$finalEligibility.Eligibility
        }
    }
    $createZip = if ($NonInteractive) { $false }
    else {
        (Read-SupportDiagnosticYesNoUnknown -QuestionKey 'diag_preview_question' -NoUnknown) -eq 'YES'
    }
    if (-not $createZip) {
        Write-SupportDiagnosticText -Key 'diag_zip_declined' -ForegroundColor Yellow
        return [pscustomobject]@{
            Result = 'PASS_ZIP_DECLINED'
            ExitCode = 0
            DiagnosticId = $diagnosticId
            OutputDirectory = $outputDirectory
            Archive = $null
            Eligibility = [string]$finalEligibility.Eligibility
        }
    }

    $archivePath = "$outputDirectory.zip"
    New-ClawLabDiagnosticArchive -SourceDirectory $outputDirectory -ArchivePath $archivePath
    Write-SupportDiagnosticText -Key 'diag_zip_created' -Arguments @($archivePath) `
        -ForegroundColor Green
    return [pscustomobject]@{
        Result = 'PASS'
        ExitCode = 0
        DiagnosticId = $diagnosticId
        OutputDirectory = $outputDirectory
        Archive = $archivePath
        Eligibility = [string]$finalEligibility.Eligibility
    }
}

if ($LibraryOnly) { return }

. $script:LocalizationPath
$script:SelectedLanguage = Initialize-ClawLabLocalization -Language $Language

try {
    $result = Invoke-ClawLabFullSupportDiagnostic `
        -ProvidedQuestionnaire $QuestionnaireInput `
        -ProvidedAutomatedDiagnostics $AutomatedDiagnosticsInput
    $result | Format-List | Out-Host
    exit [int]$result.ExitCode
}
catch {
    Write-Host ([string]$_.Exception.Message) -ForegroundColor Red
    exit 20
}
