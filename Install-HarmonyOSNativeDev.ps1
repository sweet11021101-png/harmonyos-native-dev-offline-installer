[CmdletBinding()]
param(
    [string]$TargetHome = [Environment]::GetFolderPath('UserProfile'),
    [switch]$SkipCodexInstall
)

$ErrorActionPreference = 'Stop'
$pluginName = 'harmonyos-native-dev'
$displayName = 'HarmonyOS Native Dev'
$requiredSkills = @(
    'arkts-error-fixes',
    'arkts-grammar-standards',
    'arkts-runtime-fix',
    'deveco-create-project'
)

function Add-ObjectPropertyIfMissing {
    param(
        [Parameter(Mandatory = $true)]$InputObject,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)]$Value
    )

    if (-not $InputObject.PSObject.Properties[$Name]) {
        $InputObject | Add-Member -MemberType NoteProperty -Name $Name -Value $Value
    }
}

try {
    if ([string]::IsNullOrWhiteSpace($TargetHome)) {
        throw 'TargetHome cannot be empty.'
    }

    $targetHomePath = [IO.Path]::GetFullPath($TargetHome.Trim())
    $sourcePlugin = Join-Path $PSScriptRoot 'payload\harmonyos-native-dev'
    $sourceManifestPath = Join-Path $sourcePlugin '.codex-plugin\plugin.json'

    if (-not (Test-Path -LiteralPath $sourceManifestPath -PathType Leaf)) {
        throw "The offline package is incomplete: missing $sourceManifestPath"
    }

    try {
        $sourceManifest = Get-Content -LiteralPath $sourceManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    catch {
        throw "The bundled plugin manifest is invalid: $($_.Exception.Message)"
    }

    if ($sourceManifest.name -ne $pluginName) {
        throw "The bundled plugin identity is invalid. Expected '$pluginName', found '$($sourceManifest.name)'."
    }

    foreach ($skill in $requiredSkills) {
        $skillManifest = Join-Path $sourcePlugin "skills\$skill\SKILL.md"
        if (-not (Test-Path -LiteralPath $skillManifest -PathType Leaf)) {
            throw "The offline package is incomplete: missing skill '$skill'."
        }
    }

    $marketplaceDirectory = Join-Path $targetHomePath '.agents\plugins'
    $marketplacePath = Join-Path $marketplaceDirectory 'marketplace.json'
    $pluginParent = Join-Path $targetHomePath 'plugins'
    $pluginTarget = Join-Path $pluginParent $pluginName

    $resolvedPluginParent = [IO.Path]::GetFullPath($pluginParent).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $resolvedPluginTarget = [IO.Path]::GetFullPath($pluginTarget)
    if (-not $resolvedPluginTarget.StartsWith($resolvedPluginParent, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Refusing to install outside the intended personal plugin directory.'
    }

    $marketplaceExisted = Test-Path -LiteralPath $marketplacePath -PathType Leaf
    if ($marketplaceExisted) {
        try {
            $marketplace = Get-Content -LiteralPath $marketplacePath -Raw -Encoding UTF8 | ConvertFrom-Json
        }
        catch {
            throw "The existing personal marketplace is not valid JSON. No files were changed. File: $marketplacePath"
        }

        if ($null -eq $marketplace -or $marketplace -is [Array]) {
            throw "The existing personal marketplace has an unsupported structure. No files were changed. File: $marketplacePath"
        }
        Add-ObjectPropertyIfMissing -InputObject $marketplace -Name 'name' -Value 'personal'
        if ([string]::IsNullOrWhiteSpace([string]$marketplace.name) -or $marketplace.name -notmatch '^[A-Za-z0-9_-]+$') {
            throw "The existing marketplace name is invalid. No files were changed. File: $marketplacePath"
        }
        Add-ObjectPropertyIfMissing -InputObject $marketplace -Name 'interface' -Value ([PSCustomObject][ordered]@{ displayName = 'Personal' })
        if ($null -eq $marketplace.interface) {
            $marketplace.interface = [PSCustomObject][ordered]@{ displayName = 'Personal' }
        }
        else {
            Add-ObjectPropertyIfMissing -InputObject $marketplace.interface -Name 'displayName' -Value 'Personal'
        }
        Add-ObjectPropertyIfMissing -InputObject $marketplace -Name 'plugins' -Value @()
    }
    else {
        $marketplace = [PSCustomObject][ordered]@{
            name = 'personal'
            interface = [PSCustomObject][ordered]@{
                displayName = 'Personal'
            }
            plugins = @()
        }
    }

    $entry = [PSCustomObject][ordered]@{
        name = $pluginName
        source = [PSCustomObject][ordered]@{
            source = 'local'
            path = './plugins/harmonyos-native-dev'
        }
        policy = [PSCustomObject][ordered]@{
            installation = 'AVAILABLE'
            authentication = 'ON_INSTALL'
        }
        category = 'Developer Tools'
    }

    $preservedEntries = @($marketplace.plugins | Where-Object { $_.name -ne $pluginName })
    $marketplace.plugins = @($preservedEntries + $entry)
    $marketplaceJson = $marketplace | ConvertTo-Json -Depth 100
    $marketplaceName = [string]$marketplace.name

    New-Item -ItemType Directory -Path $pluginParent -Force | Out-Null
    New-Item -ItemType Directory -Path $marketplaceDirectory -Force | Out-Null

    $uniqueToken = [Guid]::NewGuid().ToString('N')
    # Keep the staging name short for Windows PowerShell 5.1 when long paths are disabled.
    $stagingPlugin = Join-Path $pluginParent ('.hnd-' + $uniqueToken.Substring(0, 8))
    $stagingMarketplace = Join-Path $marketplaceDirectory (".marketplace-$uniqueToken.tmp")
    Copy-Item -LiteralPath $sourcePlugin -Destination $stagingPlugin -Recurse -Force
    Set-Content -LiteralPath $stagingMarketplace -Value $marketplaceJson -Encoding UTF8

    $sourceFileCount = @(Get-ChildItem -LiteralPath $sourcePlugin -Recurse -Force -File).Count
    $stagedFileCount = @(Get-ChildItem -LiteralPath $stagingPlugin -Recurse -Force -File).Count
    if ($sourceFileCount -ne $stagedFileCount) {
        throw "Payload copy verification failed. Expected $sourceFileCount files, copied $stagedFileCount."
    }

    $timestamp = Get-Date -Format 'yyyyMMdd-HHmmssfff'
    $pluginBackup = $null
    $marketplaceBackup = $null
    $newPluginCommitted = $false

    try {
        if (Test-Path -LiteralPath $pluginTarget) {
            $pluginBackup = Join-Path $pluginParent (".hnd-backup-$timestamp")
            Move-Item -LiteralPath $pluginTarget -Destination $pluginBackup
        }

        Move-Item -LiteralPath $stagingPlugin -Destination $pluginTarget
        $newPluginCommitted = $true

        if ($marketplaceExisted) {
            $marketplaceBackup = "$marketplacePath.backup-$timestamp"
            Copy-Item -LiteralPath $marketplacePath -Destination $marketplaceBackup
        }
        Move-Item -LiteralPath $stagingMarketplace -Destination $marketplacePath -Force
    }
    catch {
        if ($newPluginCommitted -and (Test-Path -LiteralPath $pluginTarget)) {
            Remove-Item -LiteralPath $pluginTarget -Recurse -Force
        }
        if ($pluginBackup -and (Test-Path -LiteralPath $pluginBackup)) {
            Move-Item -LiteralPath $pluginBackup -Destination $pluginTarget
        }
        if ($marketplaceBackup -and (Test-Path -LiteralPath $marketplaceBackup)) {
            Copy-Item -LiteralPath $marketplaceBackup -Destination $marketplacePath -Force
        }
        throw
    }
    finally {
        if (Test-Path -LiteralPath $stagingPlugin) {
            Remove-Item -LiteralPath $stagingPlugin -Recurse -Force
        }
        if (Test-Path -LiteralPath $stagingMarketplace) {
            Remove-Item -LiteralPath $stagingMarketplace -Force
        }
    }

    $installedByCli = $false
    if (-not $SkipCodexInstall) {
        $codex = Get-Command codex -ErrorAction SilentlyContinue
        if ($codex) {
            Write-Host "Registering $displayName with ChatGPT/Codex..."
            & $codex.Source plugin add "$pluginName@$marketplaceName"
            $installedByCli = ($LASTEXITCODE -eq 0)
            if (-not $installedByCli) {
                Write-Warning 'Automatic plugin installation was not available. The plugin is still registered in the Personal source.'
            }
        }
    }

    Write-Host ''
    Write-Host "$displayName files were installed successfully." -ForegroundColor Green
    Write-Host "Plugin source: $pluginTarget"
    Write-Host "Marketplace:   $marketplacePath"
    if ($pluginBackup) {
        Write-Host "Previous plugin backup: $pluginBackup"
    }
    if ($marketplaceBackup) {
        Write-Host "Marketplace backup: $marketplaceBackup"
    }
    Write-Host ''
    if ($installedByCli) {
        Write-Host 'Close ChatGPT completely, reopen it, and start a new chat.' -ForegroundColor Cyan
    }
    else {
        Write-Host 'Close ChatGPT completely and reopen it.' -ForegroundColor Cyan
        Write-Host 'Then open Plugins > Personal > HarmonyOS Native Dev and select Install.' -ForegroundColor Cyan
    }
    exit 0
}
catch {
    Write-Host ''
    Write-Host 'Installation failed. No unrelated plugins were removed.' -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
