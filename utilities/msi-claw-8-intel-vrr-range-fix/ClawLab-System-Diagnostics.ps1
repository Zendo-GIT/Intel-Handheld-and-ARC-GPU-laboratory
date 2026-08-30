# ClawLab read-only support diagnostics.
# No function in this module changes Windows, display, driver or ClawLab state.

Set-StrictMode -Version 2.0

function Invoke-ClawLabReadOnlyProbe {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][scriptblock]$Operation,
        [switch]$AllowEmpty
    )

    try {
        $value = & $Operation
        if (-not $AllowEmpty -and $null -eq $value) {
            throw "$Name returned no data."
        }
        return [pscustomobject][ordered]@{
            Success = $true
            Data = $value
            Error = $null
        }
    }
    catch {
        return [pscustomobject][ordered]@{
            Success = $false
            Data = $null
            Error = [string]$_.Exception.Message
        }
    }
}

function Get-ClawLabRegistryValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$LiteralPath,
        [Parameter(Mandatory = $true)][string]$Name
    )

    try {
        return Get-ItemPropertyValue -LiteralPath $LiteralPath -Name $Name -ErrorAction Stop
    }
    catch {
        return $null
    }
}

function Get-ClawLabCimInstance {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ClassName,
        [string]$Namespace = 'root\cimv2',
        [AllowNull()][AllowEmptyString()][string]$Filter
    )

    $cim = Get-Command Get-CimInstance -ErrorAction SilentlyContinue
    if ($null -ne $cim) {
        $parameters = @{ ClassName = $ClassName; Namespace = $Namespace; ErrorAction = 'Stop' }
        if (-not [string]::IsNullOrWhiteSpace($Filter)) { $parameters.Filter = $Filter }
        return Get-CimInstance @parameters
    }

    $parameters = @{ Class = $ClassName; Namespace = $Namespace; ErrorAction = 'Stop' }
    if (-not [string]::IsNullOrWhiteSpace($Filter)) { $parameters.Filter = $Filter }
    return Get-WmiObject @parameters
}

function ConvertFrom-ClawLabWmiText {
    [CmdletBinding()]
    param([AllowNull()][object]$Values)

    if ($null -eq $Values) { return '' }
    return (-join @($Values | Where-Object { [int]$_ -ne 0 } | ForEach-Object { [char]$_ }))
}

function Get-ClawLabByteArraySha256 {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)

    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        return ([BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '')
    }
    finally {
        $sha.Dispose()
    }
}

function Test-ClawLabKnownGamingServicesProxyCleanup {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$SourcePath)

    try {
        $system32 = [IO.Path]::GetFullPath((Join-Path $env:SystemRoot 'System32')).TrimEnd('\')
        $fullPath = [IO.Path]::GetFullPath($SourcePath)
        $directory = [IO.Path]::GetDirectoryName($fullPath).TrimEnd('\')
        $fileName = [IO.Path]::GetFileName($fullPath)
        if (-not $directory.Equals($system32, [StringComparison]::OrdinalIgnoreCase) -or
            $fileName -notmatch '(?i)^gamingservicesproxy_\d+\.dll\.0$') {
            return $false
        }

        $primaryPath = $fullPath.Substring(0, $fullPath.Length - 2)
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf) -or
            -not (Test-Path -LiteralPath $primaryPath -PathType Leaf)) {
            return $false
        }

        $pendingHash = (Get-FileHash -LiteralPath $fullPath -Algorithm SHA256 -ErrorAction Stop).Hash
        $primaryHash = (Get-FileHash -LiteralPath $primaryPath -Algorithm SHA256 -ErrorAction Stop).Hash
        if (-not $pendingHash.Equals($primaryHash, [StringComparison]::OrdinalIgnoreCase)) {
            return $false
        }

        foreach ($path in @($fullPath, $primaryPath)) {
            $signature = Get-AuthenticodeSignature -LiteralPath $path -ErrorAction Stop
            $subject = if ($null -ne $signature.SignerCertificate) {
                [string]$signature.SignerCertificate.Subject
            }
            else { '' }
            if ([string]$signature.Status -ne 'Valid' -or
                $subject -notmatch '(?i)(^|,)\s*CN=Microsoft Corporation\s*(,|$)') {
                return $false
            }
        }
        return $true
    }
    catch {
        return $false
    }
}

function Get-ClawLabPendingFileRenameDiagnosticState {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$Values,
        [AllowNull()][scriptblock]$KnownBenignVerifier
    )

    $entries = if ($null -eq $Values) { @() } else { @($Values) }
    $operations = New-Object 'System.Collections.Generic.List[object]'
    for ($index = 0; $index -lt $entries.Count; $index += 2) {
        $source = [string]$entries[$index]
        $destination = if (($index + 1) -lt $entries.Count) {
            [string]$entries[$index + 1]
        }
        else { '' }
        if ([string]::IsNullOrWhiteSpace($source)) { continue }

        # Windows 10/11 can prefix delayed operations with *1 or *2. The
        # remaining \??\ prefix is the native NT path form used at boot.
        $normalizedSource = [regex]::Replace($source, '^\*[12]', '')
        $normalizedSource = [regex]::Replace($normalizedSource, '^\\\?\?\\', '')
        $action = if ([string]::IsNullOrWhiteSpace($destination)) { 'DELETE' } else { 'RENAME' }
        $fileName = try { [IO.Path]::GetFileName($normalizedSource) } catch { '' }
        $directory = try { [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($normalizedSource)) } catch { '' }
        $system32 = try { [IO.Path]::GetFullPath((Join-Path $env:SystemRoot 'System32')).TrimEnd('\') } catch { '' }
        $gamingServicesCandidate = $action -eq 'DELETE' -and
            $fileName -match '(?i)^gamingservicesproxy_\d+\.dll\.0$' -and
            -not [string]::IsNullOrWhiteSpace($directory) -and
            $directory.TrimEnd('\').Equals($system32, [StringComparison]::OrdinalIgnoreCase)

        $knownBenign = $false
        if ($gamingServicesCandidate) {
            try {
                $knownBenign = if ($null -ne $KnownBenignVerifier) {
                    [bool](& $KnownBenignVerifier $normalizedSource)
                }
                else {
                    Test-ClawLabKnownGamingServicesProxyCleanup -SourcePath $normalizedSource
                }
            }
            catch {
                $knownBenign = $false
            }
        }

        $category = if ($knownBenign) {
            'BENIGN_MICROSOFT_GAMING_SERVICES_CLEANUP'
        }
        elseif ($gamingServicesCandidate) {
            'UNVERIFIED_GAMING_SERVICES_PROXY_CLEANUP'
        }
        else {
            'OTHER_PENDING_FILE_OPERATION'
        }
        $artifactClass = if ($gamingServicesCandidate) {
            'GAMING_SERVICES_PROXY_VERSIONED_BACKUP'
        }
        else { 'OTHER' }

        # Deliberately exclude source and destination paths from the exported
        # object. Only privacy-safe component classifications leave the PC.
        $operations.Add([pscustomobject][ordered]@{
                Category = $category
                Action = $action
                ArtifactClass = $artifactClass
                KnownBenign = $knownBenign
            })
    }

    $knownBenignCount = @($operations | Where-Object { $_.KnownBenign }).Count
    $operationCount = $operations.Count
    return [pscustomobject][ordered]@{
        Present = ($operationCount -gt 0)
        OperationCount = $operationCount
        KnownBenignOperationCount = $knownBenignCount
        OtherOperationCount = ($operationCount - $knownBenignCount)
        OnlyKnownBenignCleanup = ($operationCount -gt 0 -and $knownBenignCount -eq $operationCount)
        Classifications = @($operations | ForEach-Object { [string]$_.Category } | Sort-Object -Unique)
        Operations = $operations.ToArray()
        RawPathsIncluded = $false
    }
}

function Get-ClawLabWindowsDiagnosticState {
    [CmdletBinding()]
    param()

    $currentVersionPath = 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $computer = Get-ClawLabCimInstance -ClassName Win32_ComputerSystem | Select-Object -First 1
    $os = Get-ClawLabCimInstance -ClassName Win32_OperatingSystem | Select-Object -First 1
    $bios = Get-ClawLabCimInstance -ClassName Win32_BIOS | Select-Object -First 1
    $oemPath = 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation'

    $pendingReasons = New-Object 'System.Collections.Generic.List[string]'
    if (Test-Path -LiteralPath 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') {
        $pendingReasons.Add('ComponentBasedServicing')
    }
    if (Test-Path -LiteralPath 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') {
        $pendingReasons.Add('WindowsUpdate')
    }
    $pendingFileRename = Get-ClawLabRegistryValue `
        -LiteralPath 'Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Session Manager' `
        -Name 'PendingFileRenameOperations'
    $pendingFileState = Get-ClawLabPendingFileRenameDiagnosticState -Values $pendingFileRename
    if ($pendingFileState.Present) { $pendingReasons.Add('PendingFileRenameOperations') }
    $required = ($pendingReasons.Count -gt 0)
    $onlyBenignGamingServicesCleanup = $required -and $pendingReasons.Count -eq 1 -and
        $pendingFileState.OnlyKnownBenignCleanup
    $actionable = $required -and -not $onlyBenignGamingServicesCleanup
    $disposition = if (-not $required) { 'NONE' }
    elseif ($onlyBenignGamingServicesCleanup) { 'BENIGN_MICROSOFT_GAMING_SERVICES_CLEANUP_ONLY' }
    else { 'ACTIONABLE_RESTART_PENDING' }

    $recovery = Invoke-ClawLabReadOnlyProbe -Name 'Windows Recovery Environment' -AllowEmpty -Operation {
        $reagent = Join-Path $env:SystemRoot 'System32\reagentc.exe'
        if (-not (Test-Path -LiteralPath $reagent -PathType Leaf)) {
            return [pscustomobject]@{ ToolAvailable = $false; QuerySucceeded = $false; Enabled = $null }
        }
        $output = @(& $reagent /info 2>&1 | ForEach-Object { [string]$_ })
        $exitCode = $LASTEXITCODE
        $joined = $output -join "`n"
        $enabledPattern = '(?i)\b(enabled|active|activated|activ|aktiviert|abilitato|habilitado|wlacz)\b'
        return [pscustomobject]@{
            ToolAvailable = $true
            QuerySucceeded = ($exitCode -eq 0)
            Enabled = if ($exitCode -eq 0) { [regex]::IsMatch($joined, $enabledPattern) } else { $null }
        }
    }

    return [pscustomobject][ordered]@{
        Manufacturer = [string]$computer.Manufacturer
        Model = [string]$computer.Model
        SystemType = [string]$computer.SystemType
        OemInformation = [ordered]@{
            Manufacturer = [string](Get-ClawLabRegistryValue -LiteralPath $oemPath -Name 'Manufacturer')
            Model = [string](Get-ClawLabRegistryValue -LiteralPath $oemPath -Name 'Model')
            SupportProvider = [string](Get-ClawLabRegistryValue -LiteralPath $oemPath -Name 'SupportProvider')
        }
        Windows = [ordered]@{
            Caption = [string]$os.Caption
            Version = [string]$os.Version
            BuildNumber = [string]$os.BuildNumber
            Architecture = [string]$os.OSArchitecture
            ProductName = [string](Get-ClawLabRegistryValue -LiteralPath $currentVersionPath -Name 'ProductName')
            DisplayVersion = [string](Get-ClawLabRegistryValue -LiteralPath $currentVersionPath -Name 'DisplayVersion')
            EditionId = [string](Get-ClawLabRegistryValue -LiteralPath $currentVersionPath -Name 'EditionID')
            InstallationType = [string](Get-ClawLabRegistryValue -LiteralPath $currentVersionPath -Name 'InstallationType')
            CurrentBuild = [string](Get-ClawLabRegistryValue -LiteralPath $currentVersionPath -Name 'CurrentBuild')
            Ubr = Get-ClawLabRegistryValue -LiteralPath $currentVersionPath -Name 'UBR'
            BuildBranch = [string](Get-ClawLabRegistryValue -LiteralPath $currentVersionPath -Name 'BuildBranch')
        }
        Bios = [ordered]@{
            Manufacturer = [string]$bios.Manufacturer
            Version = @($bios.BIOSVersion | ForEach-Object { [string]$_ })
            SmbiosVersion = [string]$bios.SMBIOSBIOSVersion
        }
        RecoveryEnvironment = $recovery
        PendingRestart = [ordered]@{
            Required = $required
            Actionable = $actionable
            Disposition = $disposition
            ReasonCount = $pendingReasons.Count
            Reasons = $pendingReasons.ToArray()
            PendingFileOperations = $pendingFileState
        }
    }
}

function Get-ClawLabExecutionPolicyState {
    [CmdletBinding()]
    param()

    $records = @()
    try {
        $records = @(Get-ExecutionPolicy -List | ForEach-Object {
                [pscustomobject]@{
                    Scope = [string]$_.Scope
                    Policy = [string]$_.ExecutionPolicy
                }
            })
    }
    catch {
        $records = @([pscustomobject]@{ Scope = 'QUERY_FAILED'; Policy = [string]$_.Exception.Message })
    }
    return $records
}

function Get-ClawLabServiceState {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string[]]$Names)

    $records = @()
    foreach ($name in $Names) {
        try {
            $service = Get-Service -Name $name -ErrorAction Stop
            $startMode = $null
            try {
                $wmi = Get-ClawLabCimInstance -ClassName Win32_Service `
                    -Filter ("Name='{0}'" -f $name.Replace("'", "''")) | Select-Object -First 1
                $startMode = [string]$wmi.StartMode
            }
            catch {}
            $records += [pscustomobject]@{
                Name = $name
                Present = $true
                Status = [string]$service.Status
                StartMode = $startMode
            }
        }
        catch {
            $records += [pscustomobject]@{
                Name = $name
                Present = $false
                Status = $null
                StartMode = $null
            }
        }
    }
    return $records
}

function Get-ClawLabSecurityDiagnosticState {
    [CmdletBinding()]
    param()

    $uacPath = 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    $ciPath = 'Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\CI\Policy'
    $applockerPath = 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\SrpV2'
    $wdacActive = Join-Path $env:SystemRoot 'System32\CodeIntegrity\CiPolicies\Active'
    $wdacPolicyCount = if (Test-Path -LiteralPath $wdacActive -PathType Container) {
        @(Get-ChildItem -LiteralPath $wdacActive -Filter '*.cip' -File -ErrorAction SilentlyContinue).Count
    }
    else { 0 }

    $deviceGuard = Invoke-ClawLabReadOnlyProbe -Name 'Device Guard' -AllowEmpty -Operation {
        $record = Get-ClawLabCimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' `
            -ClassName Win32_DeviceGuard | Select-Object -First 1
        if ($null -eq $record) { return $null }
        return [pscustomobject]@{
            VirtualizationBasedSecurityStatus = [int]$record.VirtualizationBasedSecurityStatus
            SecurityServicesConfigured = @($record.SecurityServicesConfigured | ForEach-Object { [int]$_ })
            SecurityServicesRunning = @($record.SecurityServicesRunning | ForEach-Object { [int]$_ })
            CodeIntegrityPolicyEnforcementStatus = [int]$record.CodeIntegrityPolicyEnforcementStatus
            UsermodeCodeIntegrityPolicyEnforcementStatus = [int]$record.UsermodeCodeIntegrityPolicyEnforcementStatus
        }
    }

    $defender = Invoke-ClawLabReadOnlyProbe -Name 'Microsoft Defender' -AllowEmpty -Operation {
        $command = Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue
        if ($null -eq $command) { return $null }
        $state = Get-MpComputerStatus -ErrorAction Stop
        return [pscustomobject]@{
            AmServiceEnabled = [bool]$state.AMServiceEnabled
            AntivirusEnabled = [bool]$state.AntivirusEnabled
            RealTimeProtectionEnabled = [bool]$state.RealTimeProtectionEnabled
            IsTamperProtected = if ('IsTamperProtected' -in $state.PSObject.Properties.Name) {
                [bool]$state.IsTamperProtected
            }
            else { $null }
        }
    }

    return [pscustomobject][ordered]@{
        PowerShell = [ordered]@{
            Edition = [string]$PSVersionTable.PSEdition
            Version = [string]$PSVersionTable.PSVersion
            LanguageMode = [string]$ExecutionContext.SessionState.LanguageMode
            ExecutionPolicies = @(Get-ClawLabExecutionPolicyState)
        }
        Uac = [ordered]@{
            EnableLua = Get-ClawLabRegistryValue -LiteralPath $uacPath -Name 'EnableLUA'
            ConsentPromptBehaviorAdmin = Get-ClawLabRegistryValue -LiteralPath $uacPath -Name 'ConsentPromptBehaviorAdmin'
            PromptOnSecureDesktop = Get-ClawLabRegistryValue -LiteralPath $uacPath -Name 'PromptOnSecureDesktop'
            FilterAdministratorToken = Get-ClawLabRegistryValue -LiteralPath $uacPath -Name 'FilterAdministratorToken'
        }
        SmartAppControl = [ordered]@{
            VerifiedAndReputablePolicyState = Get-ClawLabRegistryValue `
                -LiteralPath $ciPath -Name 'VerifiedAndReputablePolicyState'
            SkuPolicyRequired = Get-ClawLabRegistryValue -LiteralPath $ciPath -Name 'SkuPolicyRequired'
        }
        Wdac = [ordered]@{
            ActivePolicyCount = $wdacPolicyCount
            LegacySipolicyPresent = Test-Path -LiteralPath `
                (Join-Path $env:SystemRoot 'System32\CodeIntegrity\SiPolicy.p7b') -PathType Leaf
        }
        AppLocker = [ordered]@{
            PolicyRegistryPresent = Test-Path -LiteralPath $applockerPath
        }
        DeviceGuard = $deviceGuard
        Defender = $defender
        Services = @(Get-ClawLabServiceState -Names @(
                'Schedule', 'Winmgmt', 'AppIDSvc', 'SecurityHealthService',
                'DisplayEnhancementService', 'igccservice'
            ))
    }
}

function ConvertTo-ClawLabPrincipalClass {
    [CmdletBinding()]
    param(
        [AllowNull()][AllowEmptyString()][string]$Identity,
        [AllowNull()][AllowEmptyString()][string]$CurrentSid
    )

    if ([string]::IsNullOrWhiteSpace($Identity)) { return 'UNKNOWN' }
    $value = $Identity.ToUpperInvariant()
    if ($value -match '(^|\\)SYSTEM$|S-1-5-18$') { return 'SYSTEM' }
    if ($value -match '(^|\\)ADMINISTRATORS$|S-1-5-32-544$') { return 'ADMINISTRATORS' }
    if ($value -match '(^|\\)USERS$|S-1-5-32-545$') { return 'USERS' }
    if ($value -match 'TRUSTEDINSTALLER') { return 'TRUSTED_INSTALLER' }
    if ($value -match 'ALL APPLICATION PACKAGES|S-1-15-2-1') { return 'ALL_APPLICATION_PACKAGES' }
    if (-not [string]::IsNullOrWhiteSpace($CurrentSid)) {
        try {
            $sid = if ($Identity -match '^S-1-') {
                [Security.Principal.SecurityIdentifier]::new($Identity).Value
            }
            else {
                ([Security.Principal.NTAccount]::new($Identity)).Translate(
                    [Security.Principal.SecurityIdentifier]).Value
            }
            if ($sid -eq $CurrentSid) { return 'CURRENT_USER' }
        }
        catch {}
    }
    return 'OTHER_PRINCIPAL'
}

function Get-ClawLabAclSummary {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$LiteralPath,
        [Parameter(Mandatory = $true)][string]$Label,
        [AllowNull()][AllowEmptyString()][string]$CurrentSid
    )

    if (-not (Test-Path -LiteralPath $LiteralPath)) {
        return [pscustomobject]@{
            Label = $Label
            Present = $false
            OwnerClass = $null
            Access = @()
            Error = $null
        }
    }
    try {
        $acl = Get-Acl -LiteralPath $LiteralPath -ErrorAction Stop
        $access = @($acl.Access | ForEach-Object {
                [pscustomobject]@{
                    PrincipalClass = ConvertTo-ClawLabPrincipalClass `
                        -Identity ([string]$_.IdentityReference.Value) -CurrentSid $CurrentSid
                    Rights = [string]$_.FileSystemRights
                    Type = [string]$_.AccessControlType
                    Inherited = [bool]$_.IsInherited
                }
            } | Sort-Object PrincipalClass, Rights, Type, Inherited -Unique)
        return [pscustomobject]@{
            Label = $Label
            Present = $true
            OwnerClass = ConvertTo-ClawLabPrincipalClass -Identity ([string]$acl.Owner) `
                -CurrentSid $CurrentSid
            Access = $access
            Error = $null
        }
    }
    catch {
        return [pscustomobject]@{
            Label = $Label
            Present = $true
            OwnerClass = $null
            Access = @()
            Error = [string]$_.Exception.Message
        }
    }
}

function Get-ClawLabRelevantAclState {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$PackageRoot)

    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $sid = if ($null -ne $identity.User) { [string]$identity.User.Value } else { '' }
    $targets = @(
        [pscustomobject]@{ Path = $env:SystemRoot; Label = 'WINDOWS_ROOT' },
        [pscustomobject]@{ Path = (Join-Path $env:SystemRoot 'System32'); Label = 'WINDOWS_SYSTEM32' },
        [pscustomobject]@{ Path = $env:ProgramData; Label = 'PROGRAMDATA_ROOT' },
        [pscustomobject]@{ Path = $PackageRoot; Label = 'CLAWLAB_PACKAGE' },
        [pscustomobject]@{ Path = (Join-Path $env:LOCALAPPDATA 'ClawLab'); Label = 'CLAWLAB_USER_STATE' },
        [pscustomobject]@{ Path = (Join-Path $env:ProgramData 'ClawLab-VRR-Privileged'); Label = 'CLAWLAB_PROTECTED_RUNTIME' }
    )
    return @($targets | ForEach-Object {
            Get-ClawLabAclSummary -LiteralPath ([string]$_.Path) -Label ([string]$_.Label) `
                -CurrentSid $sid
        })
}

function Get-ClawLabKnownThirdPartyState {
    [CmdletBinding()]
    param()

    $definitions = @(
        [pscustomobject]@{ Key = 'CLAWTWEAKS'; Pattern = 'ClawTweaks'; Category = 'SUPPORTED_VRR_COEXISTENCE_FROM_3_0' },
        [pscustomobject]@{ Key = 'CRU'; Pattern = 'Custom Resolution Utility|ToastyX.*CRU'; Category = 'VRR_EDID_TOOL' },
        [pscustomobject]@{ Key = 'WINHANCE'; Pattern = 'WinHance'; Category = 'WINDOWS_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'OOSU10'; Pattern = 'O&O ShutUp10|ShutUp10'; Category = 'WINDOWS_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'NTLITE'; Pattern = 'NTLite'; Category = 'WINDOWS_IMAGE_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'TINY11'; Pattern = 'Tiny11|tiny11builder'; Category = 'WINDOWS_IMAGE_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'ATLASOS'; Pattern = 'AtlasOS|Atlas Playbook'; Category = 'WINDOWS_IMAGE_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'REVIOS'; Pattern = 'ReviOS|Revision Tool'; Category = 'WINDOWS_IMAGE_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'AME'; Pattern = 'AME Wizard|Ameliorated'; Category = 'WINDOWS_IMAGE_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'MSMG'; Pattern = 'MSMG Toolkit'; Category = 'WINDOWS_IMAGE_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'WINUTIL'; Pattern = 'Chris Titus|WinUtil'; Category = 'WINDOWS_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'DEBLOAT_SCRIPT'; Pattern = 'Sophia Script|BloatyNosy|Win11Debloat|Windows10Debloater'; Category = 'WINDOWS_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'MSI_CENTER'; Pattern = 'MSI Center'; Category = 'OEM_MANAGEMENT_TOOL' },
        [pscustomobject]@{ Key = 'SPECIAL_K'; Pattern = '^Special K$'; Category = 'GAME_PRESENTATION_TOOL' }
    )

    $uninstallRoots = @(
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
        'Registry::HKEY_CURRENT_USER\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    )
    $detectedItems = @()
    foreach ($root in $uninstallRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        foreach ($key in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
            $displayName = [string](Get-ClawLabRegistryValue -LiteralPath $key.PSPath -Name 'DisplayName')
            if ([string]::IsNullOrWhiteSpace($displayName)) { continue }
            foreach ($definition in $definitions) {
                if ($displayName -match [string]$definition.Pattern) {
                    $detectedItems += [pscustomobject]@{
                        Key = [string]$definition.Key
                        Category = [string]$definition.Category
                        DisplayName = $displayName
                        Version = [string](Get-ClawLabRegistryValue -LiteralPath $key.PSPath -Name 'DisplayVersion')
                        DetectedBy = 'TARGETED_UNINSTALL_MATCH'
                    }
                }
            }
        }
    }

    $processDefinitions = @(
        [pscustomobject]@{ Key = 'CLAWTWEAKS'; Names = @('ClawTweaks', 'ClawTweaks.Helper'); Category = 'SUPPORTED_VRR_COEXISTENCE_FROM_3_0' },
        [pscustomobject]@{ Key = 'WINHANCE'; Names = @('WinHance'); Category = 'WINDOWS_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'OOSU10'; Names = @('OOSU10', 'OOSU10Plus'); Category = 'WINDOWS_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'NTLITE'; Names = @('NTLite'); Category = 'WINDOWS_IMAGE_MODIFICATION_TOOL' },
        [pscustomobject]@{ Key = 'SPECIAL_K'; Names = @('SpecialK64', 'SpecialK32', 'SKIF'); Category = 'GAME_PRESENTATION_TOOL' }
    )
    foreach ($definition in $processDefinitions) {
        foreach ($name in $definition.Names) {
            if ($null -ne (Get-Process -Name $name -ErrorAction SilentlyContinue | Select-Object -First 1)) {
                $detectedItems += [pscustomobject]@{
                    Key = [string]$definition.Key
                    Category = [string]$definition.Category
                    DisplayName = [string]$definition.Key
                    Version = $null
                    DetectedBy = 'TARGETED_RUNNING_PROCESS'
                }
            }
        }
    }

    $overrideCount = 0
    try {
        $monitorIds = @(Get-ClawLabCimInstance -Namespace 'root\wmi' -ClassName WmiMonitorID)
        foreach ($monitor in $monitorIds) {
            $instanceId = [string]$monitor.InstanceName -replace '_\d+$', ''
            $override = "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Enum\$instanceId\Device Parameters\EDID_OVERRIDE"
            if (Test-Path -LiteralPath $override -PathType Container) {
                $overrideCount += @((Get-Item -LiteralPath $override).GetValueNames()).Count
            }
        }
    }
    catch {}

    return [pscustomobject][ordered]@{
        TargetedMatches = @($detectedItems | Sort-Object Key, DisplayName, Version, DetectedBy -Unique)
        ActiveEdidOverrideValueCount = $overrideCount
        GeneralSoftwareInventoryCollected = $false
        DetectionScope = @($definitions | ForEach-Object { [string]$_.Key })
    }
}

function Get-ClawLabMonitorDiagnosticState {
    [CmdletBinding()]
    param()

    $records = @()
    $monitorIds = @(Get-ClawLabCimInstance -Namespace 'root\wmi' -ClassName WmiMonitorID)
    foreach ($monitor in $monitorIds) {
        $instanceId = [string]$monitor.InstanceName -replace '_\d+$', ''
        $deviceParameters = "Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Enum\$instanceId\Device Parameters"
        $edid = $null
        try {
            $edid = [byte[]](Get-ItemPropertyValue -LiteralPath $deviceParameters -Name 'EDID' -ErrorAction Stop)
        }
        catch {}
        $exactHash = $null
        $canonicalHash = $null
        $canonicalLength = 0
        $shape = 'UNAVAILABLE'
        if ($null -ne $edid -and $edid.Length -gt 0) {
            $exactHash = Get-ClawLabByteArraySha256 -Bytes $edid
            $canonicalHash = $exactHash
            $canonicalLength = $edid.Length
            $shape = 'EXACT_REPORTED_BUFFER'
            if ($edid.Length -eq 256 -and $edid[126] -eq 0) {
                $zeroTail = $true
                for ($i = 128; $i -lt 256; $i++) {
                    if ($edid[$i] -ne 0) { $zeroTail = $false; break }
                }
                if ($zeroTail) {
                    $base = New-Object byte[] 128
                    [Array]::Copy($edid, 0, $base, 0, 128)
                    $canonicalHash = Get-ClawLabByteArraySha256 -Bytes $base
                    $canonicalLength = 128
                    $shape = '128_BYTE_BASE_PLUS_ZERO_PADDING'
                }
            }
        }
        $records += [pscustomobject]@{
            Active = [bool]$monitor.Active
            Manufacturer = ConvertFrom-ClawLabWmiText -Values $monitor.ManufacturerName
            ProductCode = ConvertFrom-ClawLabWmiText -Values $monitor.ProductCodeID
            FriendlyName = ConvertFrom-ClawLabWmiText -Values $monitor.UserFriendlyName
            ReportedEdidLength = if ($null -ne $edid) { $edid.Length } else { 0 }
            ReportedEdidSha256 = $exactHash
            CanonicalEdidLength = $canonicalLength
            CanonicalEdidSha256 = $canonicalHash
            BufferShape = $shape
            RawEdidIncluded = $false
            SerialNumberIncluded = $false
        }
    }
    return $records
}

function Invoke-ClawLabScriptStatus {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ScriptPath,
        [AllowNull()][AllowEmptyString()][string]$Action
    )

    if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
        throw "Required diagnostic component is missing: $ScriptPath"
    }
    $result = if ([string]::IsNullOrWhiteSpace($Action)) {
        @(& $ScriptPath)
    }
    else {
        @(& $ScriptPath -Action $Action)
    }
    if (-not $?) { throw "Diagnostic component returned a failure exit code: $ScriptPath" }
    $objects = @($result | Where-Object { $null -ne $_ -and $_ -isnot [string] })
    if ($objects.Count -ne 1) {
        throw "Diagnostic component did not return exactly one state object: $ScriptPath"
    }
    return $objects[0]
}

function Get-ClawLabOwnedTaskDiagnosticState {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$PackageRoot)

    $taskModule = Join-Path $PackageRoot 'Scheduled-Task-Persistence.ps1'
    if (-not (Test-Path -LiteralPath $taskModule -PathType Leaf)) {
        throw "Task diagnostic module is missing: $taskModule"
    }
    . $taskModule
    $currentSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $records = @()
    foreach ($name in @(
            'ClawLab MSI Claw 8 VRR Range',
            'ClawLab MSI Claw Cursor Refresh Engine',
            'ClawLab MSI Claw Intel LFC Fix',
            'ClawLab MSI Claw Experimental Overclock Trial'
        )) {
        try {
            $task = Get-ClawLabScheduledTaskRecord -TaskName $name
            if ($null -eq $task) {
                $records += [pscustomobject]@{ Name = $name; Present = $false; QueryError = $null }
                continue
            }
            $principalClass = ConvertTo-ClawLabPrincipalClass `
                -Identity ([string]$task.PrincipalUserId) -CurrentSid $currentSid
            $records += [pscustomobject]@{
                Name = $name
                Present = $true
                State = [string]$task.State
                Enabled = [bool]$task.Enabled
                PrincipalRelation = $principalClass
                RunLevel = [int]$task.PrincipalRunLevel
                TriggerType = [int]$task.TriggerType
                TriggerDelay = [string]$task.TriggerDelay
                ActionExecutable = [string]$task.ExecutePath
                ActionArguments = [string]$task.Arguments
                QueryError = $null
            }
        }
        catch {
            $records += [pscustomobject]@{
                Name = $name
                Present = $null
                QueryError = [string]$_.Exception.Message
            }
        }
    }
    return $records
}

function Get-ClawLabCursorRefreshRuntimeDiagnosticState {
    [CmdletBinding()]
    param()

    $path = Join-Path $env:LOCALAPPDATA 'ClawLab\Cursor-Refresh-Helper\runtime-state.txt'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        return [pscustomobject][ordered]@{
            Present = $false
            State = $null
        }
    }

    $raw = [ordered]@{}
    foreach ($line in [IO.File]::ReadAllLines($path, [Text.Encoding]::UTF8)) {
        $separator = $line.IndexOf('=')
        if ($separator -le 0) { continue }
        $raw[$line.Substring(0, $separator)] = $line.Substring($separator + 1)
    }

    $state = [ordered]@{}
    foreach ($key in @(
            'SchemaVersion', 'FixVersion', 'Utc', 'Engine', 'ProcessId',
            'ProcessPriority', 'FallbackReason', 'RawInputEvents',
            'SuppressedMouseEvents', 'DesktopActivityEvents',
            'SuppressedDesktopActivityEvents', 'DesktopActivityHooks',
            'ForegroundShellHold', 'ForegroundSteamHoldActive',
            'ForegroundSteamHoldTransitions', 'ControllerHiddenPolicy',
            'FrameCadence', 'FrameCadenceTargetHz',
            'FrameCadenceTargetSource', 'FramePacerBackend',
            'PresentSyncInterval', 'Presentations', 'Resynchronizations',
            'OccludedPresents', 'SurfaceContent', 'PresentationScope',
            'IndependentFlipPolicy', 'StartupGate', 'WakeSources',
            'IdleBehavior'
        )) {
        $state[$key] = if ($raw.Contains($key)) { [string]$raw[$key] } else { $null }
    }
    return [pscustomobject][ordered]@{
        Present = $true
        State = [pscustomobject]$state
    }
}

function Get-ClawLabManagedDiagnosticState {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$PackageRoot)

    $healthPath = Join-Path $PackageRoot 'ClawLab-Health-Check.ps1'
    $vrrPath = Join-Path $PackageRoot 'MSI-Claw-VRR-Fix.ps1'
    $lfcPath = Join-Path $PackageRoot 'MSI-Claw-Intel-LFC-Fix.ps1'
    $vrrStateRoot = Join-Path $env:LOCALAPPDATA 'ClawLab\Intel-Arc-Sync-Full-Range'
    $lfcStateRoot = Join-Path $env:LOCALAPPDATA 'ClawLab\Intel-LFC-Fix'
    $transactionRoot = Join-Path $env:LOCALAPPDATA 'ClawLab\VRR-Transaction'

    $readText = {
        param($path)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
        $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
        if ($text.Length -gt 32768) { return $text.Substring(0, 32768) + '[TRUNCATED]' }
        return $text
    }

    $lfcProbe = Invoke-ClawLabReadOnlyProbe -Name 'ClawLab LFC state' -Operation {
        Invoke-ClawLabScriptStatus -ScriptPath $lfcPath -Action 'Status'
    }
    $lfcAssessment = 'DIRECT_INTEL_STATE_UNAVAILABLE'
    if ([bool]$lfcProbe.Success -and $null -ne $lfcProbe.Data -and
        $null -ne $lfcProbe.Data.CurrentState) {
        $lfcAssessment = if (
            [bool]$lfcProbe.Data.LfcFixActive -and
            -not [bool]$lfcProbe.Data.CurrentState.LowFpsSolutionEnabled -and
            -not [bool]$lfcProbe.Data.CurrentState.HighFpsSolutionEnabled) {
            'INTEL_SOLUTION_FLAGS_DISABLED_EXTERNAL_X2_REQUIRES_VBLANK_CORRELATION'
        }
        else {
            'INTEL_SOLUTION_FLAGS_NOT_IN_MANAGED_DISABLED_STATE'
        }
    }

    return [pscustomobject][ordered]@{
        Health = Invoke-ClawLabReadOnlyProbe -Name 'ClawLab health' -Operation {
            Invoke-ClawLabScriptStatus -ScriptPath $healthPath
        }
        Vrr = Invoke-ClawLabReadOnlyProbe -Name 'ClawLab VRR state' -Operation {
            Invoke-ClawLabScriptStatus -ScriptPath $vrrPath -Action 'Status'
        }
        Lfc = $lfcProbe
        LfcObservation = [ordered]@{
            Assessment = $lfcAssessment
            DirectStateAuthority = 'DIRECT_INTEL_DRIVER_READBACK'
            OverlayRole = 'OBSERVATION_ONLY_NOT_DRIVER_ATTRIBUTION'
            SpecialKIndicatorModel = 'OBSERVED_VBLANK_DIVIDED_BY_MEAN_PRESENT_FPS_OVER_1_08'
            VerificationBandFps = '32-35'
            RequiredComparison = 'SPECIAL_K_OFF_THEN_ON_AFTER_CURSOR_HELPER_WARMUP'
        }
        CursorRefreshRuntime = Invoke-ClawLabReadOnlyProbe `
            -Name 'Cursor Refresh runtime state' -Operation {
            Get-ClawLabCursorRefreshRuntimeDiagnosticState
        }
        Tasks = Invoke-ClawLabReadOnlyProbe -Name 'ClawLab task state' -Operation {
            Get-ClawLabOwnedTaskDiagnosticState -PackageRoot $PackageRoot
        }
        Artifacts = [ordered]@{
            OriginalVrrBackup = Test-Path -LiteralPath (Join-Path $vrrStateRoot 'original-profile.json') -PathType Leaf
            OriginalLfcBackup = Test-Path -LiteralPath (Join-Path $lfcStateRoot 'original-intel-vrr-solutions.json') -PathType Leaf
            ManagedMode = Test-Path -LiteralPath (Join-Path $vrrStateRoot 'managed-mode.json') -PathType Leaf
            TransactionJournal = Test-Path -LiteralPath (Join-Path $transactionRoot 'transaction.json') -PathType Leaf
            RecoveryRequired = Test-Path -LiteralPath (Join-Path $vrrStateRoot 'recovery-required.json') -PathType Leaf
            LastVrrError = & $readText (Join-Path $vrrStateRoot 'last-error.txt')
            LastExperimentalConfirmationError = & $readText `
                (Join-Path $vrrStateRoot 'experimental-confirmation-last-error.txt')
        }
        ProtectedRuntime = [ordered]@{
            RootPresent = Test-Path -LiteralPath (Join-Path $env:ProgramData 'ClawLab-VRR-Privileged') -PathType Container
            VersionDirectories = @(
                if (Test-Path -LiteralPath (Join-Path $env:ProgramData 'ClawLab-VRR-Privileged') -PathType Container) {
                    Get-ChildItem -LiteralPath (Join-Path $env:ProgramData 'ClawLab-VRR-Privileged') `
                        -Directory -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
                        ForEach-Object { [string]$_.Name }
                }
            )
        }
    }
}

function Get-ClawLabGraphicsDiagnosticState {
    [CmdletBinding()]
    param()

    $gpus = @(Get-ClawLabCimInstance -ClassName Win32_VideoController | ForEach-Object {
            [pscustomobject]@{
                Name = [string]$_.Name
                DriverVersion = [string]$_.DriverVersion
                VideoProcessor = [string]$_.VideoProcessor
                AdapterCompatibility = [string]$_.AdapterCompatibility
                CurrentResolution = if ($null -ne $_.CurrentHorizontalResolution) {
                    '{0}x{1} @ {2} Hz' -f $_.CurrentHorizontalResolution,
                        $_.CurrentVerticalResolution, $_.CurrentRefreshRate
                }
                else { $null }
                PnpDeviceIdIncluded = $false
            }
        })
    return [pscustomobject]@{
        Adapters = $gpus
        Monitors = @(Get-ClawLabMonitorDiagnosticState)
    }
}

function Get-ClawLabAutomatedDiagnostics {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$PackageRoot,
        [Parameter(Mandatory = $true)][string]$DiagnosticId
    )

    $root = [IO.Path]::GetFullPath($PackageRoot)
    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticId = $DiagnosticId
        CollectedAt = (Get-Date).ToString('o')
        ReadOnlyCollection = $true
        OfflineCollection = $true
        NetworkAccessPerformed = $false
        GeneralSoftwareInventoryCollected = $false
        PersonalFilesInspected = $false
        Windows = Invoke-ClawLabReadOnlyProbe -Name 'Windows state' -Operation {
            Get-ClawLabWindowsDiagnosticState
        }
        Security = Invoke-ClawLabReadOnlyProbe -Name 'Security state' -Operation {
            Get-ClawLabSecurityDiagnosticState
        }
        RelevantAcl = Invoke-ClawLabReadOnlyProbe -Name 'Relevant ACL state' -Operation {
            Get-ClawLabRelevantAclState -PackageRoot $root
        }
        KnownThirdParty = Invoke-ClawLabReadOnlyProbe -Name 'Known third-party state' -Operation {
            Get-ClawLabKnownThirdPartyState
        }
        Graphics = Invoke-ClawLabReadOnlyProbe -Name 'Graphics state' -Operation {
            Get-ClawLabGraphicsDiagnosticState
        }
        ClawLab = Invoke-ClawLabReadOnlyProbe -Name 'ClawLab state' -Operation {
            Get-ClawLabManagedDiagnosticState -PackageRoot $root
        }
    }
}
