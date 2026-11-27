<#
.SYNOPSIS
    Link the shared rules folder (M:\AI\rules) into a project's .cursor\rules.
.DESCRIPTION
    Creates <Project>\.cursor\rules\<LinkName> as a junction to -Source (default M:\AI\rules).
    A junction needs no admin rights or Developer Mode (a symlink would).
    Cursor then loads the *.mdc files inside it as project rules.
.EXAMPLE
    Link-AiRules.ps1                      # current directory
    Link-AiRules.ps1 -Project D:\Code\App -NoGitExclude
#>
[CmdletBinding()]
param(
    [string]$Project = (Get-Location).Path,
    [string]$LinkName = 'myRules',
    [string]$Source = 'M:\AI\rules',
    # By default the link is added to .git/info/exclude so it isn't committed; use this to skip.
    [switch]$NoGitExclude,
    # Remove the link instead of creating it.
    [switch]$Remove
)

$ErrorActionPreference = 'Stop'

$Project = (Resolve-Path -LiteralPath $Project).Path
$rulesDir = Join-Path $Project '.cursor\rules'
$link = Join-Path $rulesDir $LinkName

if ($Remove) {
    if (Test-Path -LiteralPath $link) {
        # Remove-Item on a junction deletes only the link, not the target.
        (Get-Item -LiteralPath $link -Force).Delete()
        Write-Host "Removed $link"
    } else {
        Write-Host "Nothing to remove: $link"
    }
    return
}

if (Test-Path -LiteralPath $link) {
    $item = Get-Item -LiteralPath $link -Force
    if ($item.LinkType -and ($item.Target -contains $Source)) {
        Write-Host "Already linked: $link -> $Source"
    } else {
        throw "$link already exists and is not a link to $Source"
    }
} else {
    New-Item -ItemType Directory -Path $rulesDir -Force | Out-Null
    New-Item -ItemType Junction -Path $link -Target $Source | Out-Null
    Write-Host "Linked $link -> $Source"
}

if (-not $NoGitExclude) {
    $gitDir = Join-Path $Project '.git'
    if (Test-Path -LiteralPath $gitDir -PathType Container) {
        $exclude = Join-Path $gitDir 'info\exclude'
        New-Item -ItemType Directory -Path (Split-Path $exclude) -Force | Out-Null
        $entry = ".cursor/rules/$LinkName"
        $existing = if (Test-Path $exclude) { Get-Content $exclude } else { @() }
        if ($existing -notcontains $entry) {
            Add-Content -Path $exclude -Value $entry
            Write-Host "Added '$entry' to .git/info/exclude"
        }
    } else {
        Write-Warning "No .git folder in $Project; skipped git exclude."
    }
}
