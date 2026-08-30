# ClawLab privacy and anonymization foundation.
# This module is offline, deterministic within one diagnostic run and compatible
# with Windows PowerShell 5.1 and PowerShell 7+.

Set-StrictMode -Version 2.0

function Get-ClawLabSha256HexFromBytes {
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

function Get-ClawLabSha256HexFromFile {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$LiteralPath)

    $stream = [IO.File]::OpenRead([IO.Path]::GetFullPath($LiteralPath))
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '')
    }
    finally {
        $sha.Dispose()
        $stream.Dispose()
    }
}

function New-ClawLabDiagnosticId {
    [CmdletBinding()]
    param([datetime]$Timestamp = (Get-Date))

    $bytes = New-Object byte[] 3
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $rng.GetBytes($bytes)
    }
    finally {
        $rng.Dispose()
    }
    $suffix = ([BitConverter]::ToString($bytes)).Replace('-', '')
    return 'CLAWLAB-{0}-{1}' -f $Timestamp.ToString('yyyyMMdd-HHmmss'), $suffix
}

function ConvertTo-ClawLabModelToken {
    [CmdletBinding()]
    param(
        [AllowNull()][AllowEmptyString()][string]$SystemModel,
        [AllowNull()][AllowEmptyString()][string]$PanelKey
    )

    $combined = ('{0} {1}' -f ([string]$SystemModel), ([string]$PanelKey)).ToUpperInvariant()
    if ($combined -match 'A1M') { return 'CLAW_A1M' }
    if ($combined -match 'CLAW[_ -]?7|7[_ -]?AI') { return 'CLAW_7_AI_PLUS' }
    if ($combined -match '8[_ -]?EX|CLAW[_ -]?8.*EX') { return 'CLAW_8_EX_AI_PLUS' }
    if ($combined -match 'CLAW[_ -]?8|8[_ -]?AI|CSW0801') { return 'CLAW_8_AI_PLUS' }
    if ($combined -match 'TMA2027') { return 'CLAW_A1M_OR_7_AI_PLUS' }
    return 'CLAW_UNKNOWN_MODEL'
}

function New-ClawLabPrivacyContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$DiagnosticId,
        [AllowNull()][AllowEmptyString()][string]$SystemModel,
        [AllowNull()][AllowEmptyString()][string]$PanelKey
    )

    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $userSid = if ($null -ne $identity.User) { [string]$identity.User.Value } else { '' }
    $modelToken = ConvertTo-ClawLabModelToken -SystemModel $SystemModel -PanelKey $PanelKey
    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        DiagnosticId = $DiagnosticId
        MachineAlias = ('{0}_1' -f $modelToken)
        UserAlias = 'USER_1'
        CurrentUserSidAlias = 'SID_CURRENT_USER'
        RawComputerName = [string]$env:COMPUTERNAME
        RawUserName = [string]$env:USERNAME
        RawUserDomain = [string]$env:USERDOMAIN
        RawUserSid = $userSid
        RawUserProfile = [string]$env:USERPROFILE
        RawLocalAppData = [string]$env:LOCALAPPDATA
        RawAppData = [string]$env:APPDATA
        RawTemp = [string]$env:TEMP
        GuidAliases = @{}
        SidAliases = @{}
        PathRedactionCount = 0
        IdentityRedactionCount = 0
        PatternRedactionCount = 0
    }
}

function Get-ClawLabStableAlias {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][hashtable]$Table,
        [Parameter(Mandatory = $true)][string]$Value,
        [Parameter(Mandatory = $true)][string]$Prefix
    )

    $key = $Value.ToUpperInvariant()
    if (-not $Table.ContainsKey($key)) {
        $Table[$key] = '{0}_{1}' -f $Prefix, ($Table.Count + 1)
    }
    return [string]$Table[$key]
}

function Test-ClawLabGlobalIdentityLiteral {
    [CmdletBinding()]
    param(
        [AllowNull()][AllowEmptyString()][string]$Value,
        [Parameter(Mandatory = $true)]
        [ValidateSet('COMPUTER', 'USER', 'DOMAIN', 'SID')]
        [string]$Kind
    )

    if ([string]::IsNullOrWhiteSpace($Value)) { return $false }
    if ($Kind -eq 'SID') { return $true }

    # Three-character OEM and workgroup names such as "MSI" are not unique
    # identities. Replacing them globally corrupts stable technical values such
    # as MSI_FACTORY_PREINSTALLED and MSI Center. Exact identity properties are
    # still anonymized by Protect-ClawLabObject, regardless of this threshold.
    $minimumLength = if ($Kind -eq 'USER') { 3 } else { 4 }
    return $Value.Trim().Length -ge $minimumLength
}

function Get-ClawLabIdentityLiteralPattern {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Value)

    # Identity literals are replaced only as complete tokens. This prevents a
    # machine or account name from altering a longer enum, key or product name.
    return '(?<![A-Za-z0-9_-]){0}(?![A-Za-z0-9_-])' -f [regex]::Escape($Value)
}

function Protect-ClawLabString {
    [CmdletBinding()]
    param(
        [AllowNull()][AllowEmptyString()][string]$Value,
        [Parameter(Mandatory = $true)][object]$Context
    )

    if ($null -eq $Value) { return $null }
    $result = [string]$Value

    $pathReplacements = @(
        @([string]$Context.RawLocalAppData, '%LOCALAPPDATA%'),
        @([string]$Context.RawAppData, '%APPDATA%'),
        @([string]$Context.RawUserProfile, '%USERPROFILE%'),
        @([string]$Context.RawTemp, '%TEMP%')
    )
    foreach ($pair in $pathReplacements) {
        $raw = [string]$pair[0]
        if (-not [string]::IsNullOrWhiteSpace($raw) -and
            $result.IndexOf($raw, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $result = [regex]::Replace(
                $result,
                [regex]::Escape($raw),
                [string]$pair[1],
                [Text.RegularExpressions.RegexOptions]::IgnoreCase
            )
            $Context.PathRedactionCount = [int]$Context.PathRedactionCount + 1
        }
    }

    $identityReplacements = @(
        @('COMPUTER', [string]$Context.RawComputerName, [string]$Context.MachineAlias),
        @('DOMAIN', [string]$Context.RawUserDomain, 'DOMAIN_1'),
        @('USER', [string]$Context.RawUserName, [string]$Context.UserAlias),
        @('SID', [string]$Context.RawUserSid, [string]$Context.CurrentUserSidAlias)
    )
    foreach ($pair in $identityReplacements) {
        $kind = [string]$pair[0]
        $raw = [string]$pair[1]
        if ((Test-ClawLabGlobalIdentityLiteral -Value $raw -Kind $kind) -and
            $result.IndexOf($raw, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $result = [regex]::Replace(
                $result,
                (Get-ClawLabIdentityLiteralPattern -Value $raw),
                [string]$pair[2],
                [Text.RegularExpressions.RegexOptions]::IgnoreCase
            )
            $Context.IdentityRedactionCount = [int]$Context.IdentityRedactionCount + 1
        }
    }

    $sidPattern = '(?<![A-Za-z0-9_])S-1-(?:\d+-){1,14}\d+(?![A-Za-z0-9_])'
    $result = [regex]::Replace($result, $sidPattern, {
            param($match)
            $Context.PatternRedactionCount = [int]$Context.PatternRedactionCount + 1
            return Get-ClawLabStableAlias -Table $Context.SidAliases `
                -Value $match.Value -Prefix 'SID_OTHER'
        })

    $guidPattern = '(?i)(?<![A-F0-9])\{?[A-F0-9]{8}-[A-F0-9]{4}-[A-F0-9]{4}-[A-F0-9]{4}-[A-F0-9]{12}\}?(?![A-F0-9])'
    $result = [regex]::Replace($result, $guidPattern, {
            param($match)
            $Context.PatternRedactionCount = [int]$Context.PatternRedactionCount + 1
            return Get-ClawLabStableAlias -Table $Context.GuidAliases `
                -Value $match.Value -Prefix 'GUID'
        })

    $emailPattern = '(?i)(?<![A-Z0-9._%+-])[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}(?![A-Z0-9._%+-])'
    $result = [regex]::Replace($result, $emailPattern, {
            param($match)
            $Context.PatternRedactionCount = [int]$Context.PatternRedactionCount + 1
            return '[EMAIL_REDACTED]'
        })

    $macPattern = '(?i)(?<![A-F0-9])(?:[A-F0-9]{2}[:-]){5}[A-F0-9]{2}(?![A-F0-9])'
    $result = [regex]::Replace($result, $macPattern, {
            param($match)
            $Context.PatternRedactionCount = [int]$Context.PatternRedactionCount + 1
            return '[MAC_REDACTED]'
        })

    $ipv4Pattern = '(?<![0-9])(?:(?:25[0-5]|2[0-4][0-9]|1?[0-9]{1,2})\.){3}(?:25[0-5]|2[0-4][0-9]|1?[0-9]{1,2})(?![0-9])'
    $result = [regex]::Replace($result, $ipv4Pattern, {
            param($match)
            $Context.PatternRedactionCount = [int]$Context.PatternRedactionCount + 1
            return '[IP_REDACTED]'
        })

    $ipv6CandidatePattern = '(?i)(?<![A-F0-9:])(?:[A-F0-9]{0,4}:){2,7}[A-F0-9]{0,4}(?![A-F0-9:])'
    $result = [regex]::Replace($result, $ipv6CandidatePattern, {
            param($match)
            try {
                $address = [Net.IPAddress]::Parse([string]$match.Value)
                if ($address.AddressFamily -eq [Net.Sockets.AddressFamily]::InterNetworkV6) {
                    $Context.PatternRedactionCount = [int]$Context.PatternRedactionCount + 1
                    return '[IP_REDACTED]'
                }
            }
            catch {}
            return [string]$match.Value
        })

    $productKeyPattern = '(?i)(?<![A-Z0-9])(?:[A-Z0-9]{5}-){4}[A-Z0-9]{5}(?![A-Z0-9])'
    $result = [regex]::Replace($result, $productKeyPattern, {
            param($match)
            $Context.PatternRedactionCount = [int]$Context.PatternRedactionCount + 1
            return '[PRODUCT_KEY_REDACTED]'
        })

    return $result
}

function Test-ClawLabSensitivePropertyName {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Name)

    return $Name -match '(?i)^(Password|Passphrase|ProductKey|DigitalProductId|Token|Secret|Email|IpAddress|MacAddress|Bssid|Ssid|SerialNumber|CommandLine|RawXml|RawRegistryExport)$'
}

function ConvertTo-ClawLabDiagnosticVersion {
    [CmdletBinding()]
    param(
        [AllowNull()][AllowEmptyString()][string]$Value,
        [AllowNull()][AllowEmptyString()][string]$PropertyName
    )

    # Four-part application versions such as 3.0.0.0 can also be parsed as an
    # IPv4 address. When the value comes from an explicit version property,
    # retain every numeric component in a form that cannot be mistaken for
    # network data by the fail-closed privacy scanner.
    if (-not [string]::IsNullOrWhiteSpace($PropertyName) -and
        $PropertyName -match '(?i)^(?:Display|File|Product|Tool|Fix|Driver|IntelDriver|DiagnosticTool)?Version$' -and
        $Value -match '^\d+(?:\.\d+){3,}$') {
        return 'VERSION_{0}' -f ($Value -replace '\.', '_')
    }
    return $Value
}

function Protect-ClawLabObject {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$InputObject,
        [Parameter(Mandatory = $true)][object]$Context,
        [int]$Depth = 0,
        [AllowNull()][AllowEmptyString()][string]$PropertyName
    )

    if ($Depth -gt 24) { throw 'Privacy normalization exceeded the maximum object depth.' }
    if ($null -eq $InputObject) { return $null }
    if ($InputObject -is [string]) {
        $stringValue = ConvertTo-ClawLabDiagnosticVersion -Value ([string]$InputObject) `
            -PropertyName $PropertyName
        $identityFieldRules = @(
            @('(?i)^(ComputerName|HostName|MachineName|CsName)$', [string]$Context.RawComputerName, [string]$Context.MachineAlias),
            @('(?i)^(UserName|CurrentUserName|AccountName)$', [string]$Context.RawUserName, [string]$Context.UserAlias),
            @('(?i)^(UserDomain|CurrentUserDomain)$', [string]$Context.RawUserDomain, 'DOMAIN_1'),
            @('(?i)^(UserSid|CurrentUserSid|SecurityIdentifier)$', [string]$Context.RawUserSid, [string]$Context.CurrentUserSidAlias)
        )
        foreach ($rule in $identityFieldRules) {
            $rawIdentity = [string]$rule[1]
            if (-not [string]::IsNullOrWhiteSpace($PropertyName) -and
                $PropertyName -match [string]$rule[0] -and
                -not [string]::IsNullOrWhiteSpace($rawIdentity) -and
                [string]::Equals($stringValue, $rawIdentity, [StringComparison]::OrdinalIgnoreCase)) {
                $Context.IdentityRedactionCount = [int]$Context.IdentityRedactionCount + 1
                return [string]$rule[2]
            }
        }
        return Protect-ClawLabString -Value $stringValue -Context $Context
    }
    if ($InputObject -is [datetime]) { return $InputObject.ToString('o') }
    if ($InputObject -is [ValueType]) { return $InputObject }
    if ($InputObject -is [Collections.IDictionary]) {
        $dictionary = [ordered]@{}
        foreach ($key in @($InputObject.Keys)) {
            $name = [string]$key
            if (Test-ClawLabSensitivePropertyName -Name $name) {
                $dictionary[$name] = '[EXCLUDED_BY_PRIVACY_POLICY]'
            }
            else {
                $dictionary[$name] = Protect-ClawLabObject -InputObject $InputObject[$key] `
                    -Context $Context -Depth ($Depth + 1) -PropertyName $name
            }
        }
        return [pscustomobject]$dictionary
    }
    if ($InputObject -is [Collections.IEnumerable]) {
        return @($InputObject | ForEach-Object {
                Protect-ClawLabObject -InputObject $_ -Context $Context `
                    -Depth ($Depth + 1) -PropertyName $PropertyName
            })
    }

    $properties = @($InputObject.PSObject.Properties | Where-Object {
            $_.MemberType -in @('NoteProperty', 'Property', 'AliasProperty', 'ScriptProperty')
        })
    if ($properties.Count -gt 0) {
        $record = [ordered]@{}
        foreach ($property in $properties) {
            $name = [string]$property.Name
            if (Test-ClawLabSensitivePropertyName -Name $name) {
                $record[$name] = '[EXCLUDED_BY_PRIVACY_POLICY]'
            }
            else {
                $record[$name] = Protect-ClawLabObject -InputObject $property.Value `
                    -Context $Context -Depth ($Depth + 1) -PropertyName $name
            }
        }
        return [pscustomobject]$record
    }

    return Protect-ClawLabString -Value ([string]$InputObject) -Context $Context
}

function Test-ClawLabCaseLabel {
    [CmdletBinding()]
    param([AllowNull()][AllowEmptyString()][string]$Value)

    if ([string]::IsNullOrWhiteSpace($Value)) { return $true }
    return $Value -match '^[A-Za-z0-9][A-Za-z0-9_-]{0,31}$'
}

function Test-ClawLabPrivacyText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [Parameter(Mandatory = $true)][object]$Context,
        [AllowNull()][AllowEmptyString()][string]$SourceName
    )

    $findings = New-Object 'System.Collections.Generic.List[object]'
    $literalChecks = @(
        @('RAW_COMPUTER_NAME', 'COMPUTER', [string]$Context.RawComputerName),
        @('RAW_USER_NAME', 'USER', [string]$Context.RawUserName),
        @('RAW_USER_SID', 'SID', [string]$Context.RawUserSid),
        @('RAW_USER_PROFILE', [string]$Context.RawUserProfile),
        @('RAW_LOCAL_APPDATA', [string]$Context.RawLocalAppData),
        @('RAW_APPDATA', [string]$Context.RawAppData)
    )
    foreach ($check in $literalChecks) {
        if ($check.Count -eq 3) {
            $raw = [string]$check[2]
            if ((Test-ClawLabGlobalIdentityLiteral -Value $raw -Kind ([string]$check[1])) -and
                [regex]::IsMatch(
                    $Text,
                    (Get-ClawLabIdentityLiteralPattern -Value $raw),
                    [Text.RegularExpressions.RegexOptions]::IgnoreCase
                )) {
                $findings.Add([pscustomobject]@{ Code = [string]$check[0]; Source = $SourceName })
            }
        }
        else {
            $raw = [string]$check[1]
            if (-not [string]::IsNullOrWhiteSpace($raw) -and $raw.Length -ge 3 -and
                $Text.IndexOf($raw, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                $findings.Add([pscustomobject]@{ Code = [string]$check[0]; Source = $SourceName })
            }
        }
    }

    $patterns = [ordered]@{
        RAW_SID = '(?<![A-Za-z0-9_])S-1-(?:\d+-){1,14}\d+(?![A-Za-z0-9_])'
        RAW_GUID = '(?i)(?<![A-F0-9])\{?[A-F0-9]{8}-[A-F0-9]{4}-[A-F0-9]{4}-[A-F0-9]{4}-[A-F0-9]{12}\}?(?![A-F0-9])'
        EMAIL_ADDRESS = '(?i)(?<![A-Z0-9._%+-])[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}(?![A-Z0-9._%+-])'
        MAC_ADDRESS = '(?i)(?<![A-F0-9])(?:[A-F0-9]{2}[:-]){5}[A-F0-9]{2}(?![A-F0-9])'
        IPV4_ADDRESS = '(?<![0-9])(?:(?:25[0-5]|2[0-4][0-9]|1?[0-9]{1,2})\.){3}(?:25[0-5]|2[0-4][0-9]|1?[0-9]{1,2})(?![0-9])'
        WINDOWS_PRODUCT_KEY = '(?i)(?<![A-Z0-9])(?:[A-Z0-9]{5}-){4}[A-Z0-9]{5}(?![A-Z0-9])'
        RAW_USER_PATH = '(?i)\b[A-Z]:\\Users\\[^\\\"\r\n]+'
    }
    foreach ($entry in $patterns.GetEnumerator()) {
        if ([regex]::IsMatch($Text, [string]$entry.Value)) {
            $findings.Add([pscustomobject]@{ Code = [string]$entry.Key; Source = $SourceName })
        }
    }

    $ipv6CandidatePattern = '(?i)(?<![A-F0-9:])(?:[A-F0-9]{0,4}:){2,7}[A-F0-9]{0,4}(?![A-F0-9:])'
    foreach ($candidate in [regex]::Matches($Text, $ipv6CandidatePattern)) {
        try {
            $address = [Net.IPAddress]::Parse([string]$candidate.Value)
            if ($address.AddressFamily -eq [Net.Sockets.AddressFamily]::InterNetworkV6) {
                $findings.Add([pscustomobject]@{ Code = 'IPV6_ADDRESS'; Source = $SourceName })
                break
            }
        }
        catch {}
    }
    return $findings.ToArray()
}

function Get-ClawLabPrivacyManifest {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Context)

    return [pscustomobject][ordered]@{
        SchemaVersion = 1
        Policy = 'CLAWLAB_PRIVACY_WHITELIST_V1'
        OfflineOnly = $true
        AutomaticUpload = $false
        Telemetry = $false
        MachineAlias = [string]$Context.MachineAlias
        UserAlias = [string]$Context.UserAlias
        CollectedCategories = @(
            'Claw model family and non-unique hardware model',
            'Windows edition, build and selected security-policy state',
            'ClawLab VRR, LFC, helper, task and recovery state',
            'Intel GPU, driver, internal-panel model and EDID hashes',
            'Targeted presence of known VRR, EDID and Windows-tweaking tools',
            'Questionnaire answers supplied explicitly by the user'
        )
        ExcludedCategories = @(
            'Passwords, passphrases, tokens, secrets and product keys',
            'Email addresses, IP addresses, MAC addresses, Wi-Fi SSIDs and BSSIDs',
            'Browser history, personal documents and general software inventory',
            'Raw user name, raw computer name, raw SID and hardware serial numbers',
            'Raw autounattend.xml, answer files and arbitrary registry exports'
        )
        Transformations = @(
            'User paths are replaced with environment tokens',
            'The user is renamed USER_1',
            'The PC is renamed CLAW_<MODEL>_1',
            'SIDs and GUIDs are replaced with relationship-preserving aliases',
            'Email, IP and MAC patterns are removed',
            'A final fail-closed leak scan runs before ZIP creation'
        )
        RedactionCounters = [ordered]@{
            Paths = [int]$Context.PathRedactionCount
            Identities = [int]$Context.IdentityRedactionCount
            Patterns = [int]$Context.PatternRedactionCount
        }
    }
}
