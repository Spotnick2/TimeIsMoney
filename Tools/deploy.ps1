<#
    Tools/deploy.ps1: the development copy of TimeIsMoney (its TOC's inputs, LICENSE
    and Media textures, "## Version: dev") into a Forever AddOns folder, and the
    embedded LibGlass-1.0 through that library's own Tools/deploy.ps1.

    Which LibGlass (#121): the one the package embeds, at its .pkgmeta pin. The
    shared Use-LibAt.ps1 -Pin -KeepSet -PassThru (C:\Projects\WoW\References\Tools;
    wow-dev-tools#79, #131) returns a clean cached copy at the pin and prints its
    commit; it sets nothing in the caller's session. A set $env:LIBGLASS wins, so
    Use-LibAt.ps1 -Lib LibGlass -PR <n> -Run '...deploy.ps1...' deploys that pull
    request. If the pin can't be resolved (no network for a pin not cached yet,
    no Use-LibAt.ps1 on this machine), nothing is deployed. Two ways around it:
      -LibGlass <path>  that checkout (tests/test_deploy.ps1, and CI, pass one);
      -SiblingLibs      $env:LIBGLASS, else the sibling ..\LibGlass as it is, to
                        try local library work.
    A library that isn't at the pin (a variable, -LibGlass, -SiblingLibs) gets a
    warning: what you test may differ from the package.

    Usage:
        pwsh Tools/deploy.ps1
        pwsh Tools/deploy.ps1 -SiblingLibs
        pwsh Tools/deploy.ps1 -AddOnsPath "D:\...\_forever_\Interface\AddOns"
#>
param(
    [string]$AddOnsPath = 'C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns',
    # A LibGlass-1.0 checkout to deploy instead of the pin (the packager embeds the pin).
    [string]$LibGlass = '',
    # $env:LIBGLASS, else the sibling ..\LibGlass, instead of the pin.
    [switch]$SiblingLibs
)
$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
if (!(Test-Path -LiteralPath $AddOnsPath -PathType Container)) { throw "Missing AddOns folder: $AddOnsPath" }
$destination = Join-Path $AddOnsPath 'TimeIsMoney'
$toc = Join-Path $repoRoot 'TimeIsMoney.toc'
$tocLines = @(Get-Content -LiteralPath $toc |
    ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' -and !($_.StartsWith('#')) })
# Embedded libraries come from their own checkout, through their own deploy.
$libLines = @($tocLines | Where-Object { $_.Replace([char]92, [char]47).StartsWith('Libs/') })
foreach ($line in $libLines) {
    if ($line.Replace([char]92, [char]47) -ne 'Libs/LibGlass-1.0/LibGlass-1.0.xml') { throw "Unexpected library TOC input: $line" }
}
# The library at its .pkgmeta pin (#121), before its path is read. Use-LibAt.ps1
# -PassThru returns the path (a set $env:LIBGLASS is kept and returned as it is)
# and sets nothing. A pin it doesn't return stops the deploy here, never a
# silent sibling (Codex on GlassPanel#199). Only -SiblingLibs reads the sibling.
if ($libLines.Count -gt 0 -and !$LibGlass) {
    if ($SiblingLibs) {
        $LibGlass = if ($env:LIBGLASS) { $env:LIBGLASS } else { Join-Path (Split-Path -Parent $repoRoot) 'LibGlass' }
    } else {
        $useLibAt = 'C:\Projects\WoW\References\Tools\Use-LibAt.ps1'
        Write-Host 'LibGlass at its .pkgmeta pin (-SiblingLibs for the sibling checkout):'
        $libs = $null
        try {
            $global:LASTEXITCODE = 0
            $libs = & $useLibAt -Repo $repoRoot -Pin -KeepSet -PassThru |
                Where-Object { $_ -is [Collections.IDictionary] } | Select-Object -Last 1
            if ($LASTEXITCODE -ne 0) { $libs = $null }
        } catch {
            Write-Host $_.Exception.Message
        }
        if (!($libs -and $libs['LIBGLASS'])) {
            throw "LibGlass's pin could not be resolved by $useLibAt; nothing was deployed (-SiblingLibs deploys the sibling checkout, -LibGlass <path> another one)"
        }
        $LibGlass = $libs['LIBGLASS']
    }
}
$libDeploy = if ($LibGlass) { Join-Path $LibGlass 'Tools/deploy.ps1' } else { '' }
if ($libLines.Count -gt 0 -and !(Test-Path -LiteralPath $libDeploy -PathType Leaf)) {
    throw "LibGlass checkout not found at $LibGlass (pass -LibGlass, or -SiblingLibs with LIBGLASS set or ..\LibGlass)"
}
$inputs = @('LICENSE') + @($tocLines | Where-Object { $libLines -notcontains $_ })
$mediaRoot = Join-Path $repoRoot 'Media'
if (Test-Path -LiteralPath $mediaRoot) {
    $inputs += @(Get-ChildItem -LiteralPath $mediaRoot -Recurse -File |
        Where-Object { $_.Extension -in '.tga', '.blp', '.ogg' } |
        ForEach-Object { [IO.Path]::GetRelativePath($repoRoot, $_.FullName) })
}
foreach ($relative in $inputs) {
    $source = [IO.Path]::GetFullPath((Join-Path $repoRoot $relative))
    if (!$source.StartsWith($repoRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw "TOC input escapes repository: $relative"
    }
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing input: $relative" }
}
# The library first: its own preflight refuses an incomplete checkout before
# anything of ours is copied. A child process reports its real result (an inner
# git exit code is not the script's).
if ($libLines.Count -gt 0) {
    $pkgmeta = Join-Path $repoRoot '.pkgmeta'
    $pinned = if (Test-Path -LiteralPath $pkgmeta) {
        [regex]::Match((Get-Content -Raw $pkgmeta), 'Spotnick2/LibGlass\s+(?:tag|commit): (\S+)').Groups[1].Value
    } else { '' }
    $head = git -C $LibGlass rev-parse HEAD 2>$null
    $pinnedCommit = git -C $LibGlass rev-parse --verify --quiet "$pinned^{commit}" 2>$null
    if (!$pinned) {
        Write-Warning 'No LibGlass pin found in .pkgmeta.'
    } elseif (!$pinnedCommit) {
        Write-Warning "LibGlass checkout has no '$pinned' (the .pkgmeta pin): what you test may differ from the package."
    } elseif ($head -ne $pinnedCommit) {
        Write-Warning "LibGlass checkout is not at '$pinned' (the .pkgmeta pin): what you test may differ from the package."
    }
    pwsh -NoProfile -File $libDeploy -Addon 'TimeIsMoney' -AddOnsPath $AddOnsPath
    if ($LASTEXITCODE -ne 0) { throw "LibGlass deploy failed ($LASTEXITCODE); nothing of TimeIsMoney was copied" }
}
New-Item -ItemType Directory -Force -Path $destination | Out-Null
$uniqueInputs = @($inputs | Select-Object -Unique)
foreach ($relative in $uniqueInputs) {
    $target = Join-Path $destination $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
    Copy-Item -LiteralPath (Join-Path $repoRoot $relative) -Destination $target -Force
}
(Get-Content -LiteralPath $toc -Raw).Replace('## Version: @project-version@', '## Version: dev') |
    Set-Content -LiteralPath (Join-Path $destination 'TimeIsMoney.toc') -Encoding utf8 -NoNewline
Write-Host "Deployed to $destination. In game: /console scriptErrors 1, and /tim status once loaded."
Write-Host 'Changed files or a brand-new addon folder: /reload.'
