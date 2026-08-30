[CmdletBinding()]
param(
    [string]$OutputDirectory = '',
    [switch]$RequireDeterministic
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $PSScriptRoot '..\..'
}

$deterministicCompiler = $false
$compilerKind = 'INBOX_DOTNET_FRAMEWORK_CSC'
$compiler = $null
$frameworkRoot = $null
$frameworkCandidates = @(
    (Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'),
    (Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319')
)
$frameworkRoot = $frameworkCandidates |
    Where-Object { Test-Path -LiteralPath (Join-Path $_ 'WPF\PresentationFramework.dll') -PathType Leaf } |
    Select-Object -First 1
if ([string]::IsNullOrWhiteSpace($frameworkRoot)) {
    throw 'The inbox .NET Framework WPF reference assemblies were not found.'
}
if (-not [string]::IsNullOrWhiteSpace($env:CLAWLAB_ROSLYN_CSC)) {
    $compiler = [IO.Path]::GetFullPath($env:CLAWLAB_ROSLYN_CSC)
    if (-not (Test-Path -LiteralPath $compiler -PathType Leaf)) {
        throw "CLAWLAB_ROSLYN_CSC does not identify a compiler file: $compiler"
    }
    $deterministicCompiler = $true
    $compilerKind = 'PINNED_ROSLYN_CSC'
}
else {
    $compiler = Join-Path $frameworkRoot 'csc.exe'
}
if ([string]::IsNullOrWhiteSpace($compiler)) {
    throw 'The inbox .NET Framework C# compiler was not found.'
}
if ($RequireDeterministic -and -not $deterministicCompiler) {
    throw 'A deterministic release build requires the pinned Roslyn compiler. Run the SignPath Roslyn bootstrap first.'
}

$sources = @(
    (Join-Path $PSScriptRoot 'ClawLabCursorRefreshHelperWpf.cs'),
    (Join-Path $PSScriptRoot 'ClawLabCursorRefreshNativeDxgi.cs')
)
foreach ($source in $sources) {
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Cursor Refresh Engine source was not found: $source"
    }
}
$wpfReferenceRoot = Join-Path $frameworkRoot 'WPF'
$systemXamlReference = Join-Path $frameworkRoot 'System.Xaml.dll'
$windowsBaseReference = Join-Path $wpfReferenceRoot 'WindowsBase.dll'
$presentationCoreReference = Join-Path $wpfReferenceRoot 'PresentationCore.dll'
$presentationFrameworkReference = Join-Path $wpfReferenceRoot 'PresentationFramework.dll'
foreach ($reference in @($systemXamlReference, $windowsBaseReference, $presentationCoreReference, $presentationFrameworkReference)) {
    if (-not (Test-Path -LiteralPath $reference -PathType Leaf)) {
        throw "Required inbox WPF reference was not found: $reference"
    }
}
$outputRoot = [IO.Path]::GetFullPath($OutputDirectory)
[IO.Directory]::CreateDirectory($outputRoot) | Out-Null
$output = Join-Path $outputRoot 'ClawLab-Cursor-Refresh-Helper.exe'

$arguments = @(
    '/nologo',
    '/target:winexe',
    '/optimize+',
    '/platform:anycpu',
    "/out:$output",
    '/reference:System.dll',
    '/reference:System.Drawing.dll',
    "/reference:$systemXamlReference",
    "/reference:$windowsBaseReference",
    "/reference:$presentationCoreReference",
    "/reference:$presentationFrameworkReference",
    $sources
)
if ($deterministicCompiler) {
    $pathMapArgument = '/pathmap:"' + $PSScriptRoot + '=/_/CursorRefreshHelper"'
    $arguments = @('/deterministic+', $pathMapArgument) + $arguments
}

& $compiler @arguments
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $output -PathType Leaf)) {
    throw "Cursor Refresh Helper compilation failed with exit code $LASTEXITCODE."
}

$hash = Get-FileHash -LiteralPath $output -Algorithm SHA256
[pscustomobject]@{
    Output = $output
    SHA256 = $hash.Hash
    Compiler = $compiler
    CompilerKind = $compilerKind
    Deterministic = $deterministicCompiler
}
