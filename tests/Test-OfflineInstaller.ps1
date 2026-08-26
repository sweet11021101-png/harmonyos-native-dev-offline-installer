[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$bundleRoot = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $bundleRoot 'Install-HarmonyOSNativeDev.ps1'
$payload = Join-Path $bundleRoot 'payload\harmonyos-native-dev'

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        throw "ASSERTION FAILED: $Message"
    }
}

function Assert-Equal {
    param($Actual, $Expected, [string]$Message)
    if ($Actual -ne $Expected) {
        throw "ASSERTION FAILED: $Message (expected '$Expected', got '$Actual')"
    }
}

function Invoke-TestInstall {
    param([string]$TargetHome)
    & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File $installer -TargetHome $TargetHome -SkipCodexInstall
    if ($LASTEXITCODE -ne 0) {
        throw "Installer exited with code $LASTEXITCODE for $TargetHome"
    }
}

if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) {
    throw "Installer not found: $installer"
}
if (-not (Test-Path -LiteralPath $payload -PathType Container)) {
    throw "Plugin payload not found: $payload"
}

# Bundled media must be valid PNG files. Binary resources can otherwise be
# silently damaged by text-oriented copy or encoding conversions.
$pngSignature = [byte[]](0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)
$pngFiles = @(Get-ChildItem -LiteralPath $payload -Recurse -File -Filter '*.png')
Assert-True ($pngFiles.Count -gt 0) 'Plugin payload must contain its PNG media assets'
foreach ($pngFile in $pngFiles) {
    $pngBytes = [IO.File]::ReadAllBytes($pngFile.FullName)
    $hasPngSignature = $pngBytes.Length -ge $pngSignature.Length
    for ($index = 0; $hasPngSignature -and $index -lt $pngSignature.Length; $index++) {
        $hasPngSignature = $pngBytes[$index] -eq $pngSignature[$index]
    }
    $relativePngPath = $pngFile.FullName.Substring($payload.Length).TrimStart([IO.Path]::DirectorySeparatorChar)
    Assert-True $hasPngSignature "Bundled media must have a valid PNG signature: $relativePngPath"
}

$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('HarmonyOSNativeDevInstallerTests-' + [Guid]::NewGuid().ToString('N'))
$resolvedTempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$resolvedTempRoot = [IO.Path]::GetFullPath($tempRoot)
Assert-True ($resolvedTempRoot.StartsWith($resolvedTempBase, [StringComparison]::OrdinalIgnoreCase)) 'Test directory must stay under the OS temp directory'

try {
    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

    # Fresh install: creates a personal marketplace and copies every payload file.
    $freshHome = Join-Path $tempRoot 'fresh-home'
    New-Item -ItemType Directory -Path $freshHome -Force | Out-Null
    Invoke-TestInstall -TargetHome $freshHome

    $freshPlugin = Join-Path $freshHome 'plugins\harmonyos-native-dev'
    $freshMarketplacePath = Join-Path $freshHome '.agents\plugins\marketplace.json'
    Assert-True (Test-Path -LiteralPath (Join-Path $freshPlugin '.codex-plugin\plugin.json') -PathType Leaf) 'Fresh install must copy the plugin manifest'
    Assert-True (Test-Path -LiteralPath $freshMarketplacePath -PathType Leaf) 'Fresh install must create the personal marketplace'

    $payloadFiles = @(Get-ChildItem -LiteralPath $payload -Recurse -Force -File)
    $installedFiles = @(Get-ChildItem -LiteralPath $freshPlugin -Recurse -Force -File)
    Assert-Equal $installedFiles.Count $payloadFiles.Count 'Fresh install must copy the complete payload'

    $freshMarketplace = Get-Content -LiteralPath $freshMarketplacePath -Raw -Encoding UTF8 | ConvertFrom-Json
    Assert-Equal $freshMarketplace.name 'personal' 'Fresh marketplace must use the personal identifier'
    Assert-Equal $freshMarketplace.interface.displayName 'Personal' 'Fresh marketplace must have a display name'
    Assert-Equal @($freshMarketplace.plugins).Count 1 'Fresh marketplace must contain one plugin entry'
    Assert-Equal $freshMarketplace.plugins[0].name 'harmonyos-native-dev' 'Plugin entry must use the stable plugin identifier'
    Assert-Equal $freshMarketplace.plugins[0].source.path './plugins/harmonyos-native-dev' 'Plugin source must resolve from the personal marketplace root'
    Assert-Equal $freshMarketplace.plugins[0].policy.installation 'AVAILABLE' 'Plugin must be installable'
    Assert-Equal $freshMarketplace.plugins[0].policy.authentication 'ON_INSTALL' 'Plugin must use the supported authentication policy'

    $skillFiles = @(Get-ChildItem -LiteralPath (Join-Path $freshPlugin 'skills') -Directory | ForEach-Object { Join-Path $_.FullName 'SKILL.md' } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf })
    Assert-Equal $skillFiles.Count 4 'Installed plugin must expose all four HarmonyOS skills'

    # Existing marketplace: preserve unrelated plugins and marketplace presentation.
    $existingHome = Join-Path $tempRoot 'existing-home'
    $existingMarketplaceDirectory = Join-Path $existingHome '.agents\plugins'
    New-Item -ItemType Directory -Path $existingMarketplaceDirectory -Force | Out-Null
    $existingJson = @'
{
  "name": "personal",
  "interface": {
    "displayName": "My Personal Plugins"
  },
  "plugins": [
    {
      "name": "existing-helper",
      "source": {
        "source": "local",
        "path": "./plugins/existing-helper"
      },
      "policy": {
        "installation": "AVAILABLE",
        "authentication": "ON_INSTALL"
      },
      "category": "Productivity"
    },
    {
      "name": "harmonyos-native-dev",
      "source": {
        "source": "local",
        "path": "./plugins/old-harmonyos"
      },
      "policy": {
        "installation": "AVAILABLE",
        "authentication": "ON_INSTALL"
      },
      "category": "Developer Tools"
    }
  ]
}
'@
    Set-Content -LiteralPath (Join-Path $existingMarketplaceDirectory 'marketplace.json') -Value $existingJson -Encoding UTF8
    Invoke-TestInstall -TargetHome $existingHome

    $existingMarketplace = Get-Content -LiteralPath (Join-Path $existingMarketplaceDirectory 'marketplace.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    Assert-Equal $existingMarketplace.interface.displayName 'My Personal Plugins' 'Installer must preserve the existing marketplace display name'
    Assert-Equal @($existingMarketplace.plugins).Count 2 'Installer must preserve unrelated plugins and replace duplicates'
    Assert-Equal @($existingMarketplace.plugins | Where-Object name -eq 'existing-helper').Count 1 'Installer must preserve unrelated plugin entries'
    Assert-Equal @($existingMarketplace.plugins | Where-Object name -eq 'harmonyos-native-dev').Count 1 'Installer must avoid duplicate HarmonyOS entries'
    Assert-Equal ($existingMarketplace.plugins | Where-Object name -eq 'harmonyos-native-dev').source.path './plugins/harmonyos-native-dev' 'Installer must repair an old HarmonyOS source path'
    Assert-True (@(Get-ChildItem -LiteralPath $existingMarketplaceDirectory -Filter 'marketplace.json.backup-*' -File).Count -ge 1) 'Installer must back up an existing marketplace file'

    # Reinstall: replace stale plugin contents and keep a recoverable backup.
    $staleFile = Join-Path $existingHome 'plugins\harmonyos-native-dev\stale-file.txt'
    Set-Content -LiteralPath $staleFile -Value 'stale' -Encoding UTF8
    Invoke-TestInstall -TargetHome $existingHome
    Assert-True (-not (Test-Path -LiteralPath $staleFile)) 'Reinstall must not leave stale files in the active plugin'
    Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $existingHome 'plugins') -Directory -Filter '.hnd-backup-*').Count -ge 1) 'Reinstall must preserve a short-path backup of the previous plugin'

    # Malformed marketplace: stop before changing the plugin installation.
    $brokenHome = Join-Path $tempRoot 'broken-home'
    $brokenMarketplaceDirectory = Join-Path $brokenHome '.agents\plugins'
    New-Item -ItemType Directory -Path $brokenMarketplaceDirectory -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $brokenMarketplaceDirectory 'marketplace.json') -Value '{ not-valid-json' -Encoding UTF8
    & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File $installer -TargetHome $brokenHome -SkipCodexInstall
    Assert-True ($LASTEXITCODE -ne 0) 'Malformed marketplace must make the installer fail'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $brokenHome 'plugins\harmonyos-native-dev'))) 'Malformed marketplace must not leave a partial plugin install'

    Write-Host 'PASS: all offline installer behavior tests passed.' -ForegroundColor Green
}
finally {
    if (Test-Path -LiteralPath $resolvedTempRoot) {
        Remove-Item -LiteralPath $resolvedTempRoot -Recurse -Force
    }
}
