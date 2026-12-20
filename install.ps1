#Requires -Version 5.1
<#
.SYNOPSIS
  Install Oh My Rune into the Rune plugins folder.

.EXAMPLE
  .\install.ps1
  .\install.ps1 -Force
#>
[CmdletBinding()]
param(
  [switch]$Force
)

$ErrorActionPreference = "Stop"
$Source = $PSScriptRoot
$DestRoot = Join-Path $env:APPDATA "rune-opencode\plugins"
$Dest = Join-Path $DestRoot "oh-my-rune"

if (-not (Test-Path (Join-Path $Source "plugin.toml"))) {
  Write-Error "plugin.toml not found in $Source"
}

New-Item -ItemType Directory -Force -Path $DestRoot | Out-Null

if ((Test-Path $Dest) -and -not $Force) {
  $answer = Read-Host "Already installed at $Dest. Overwrite? [y/N]"
  if ($answer -notmatch '^[Yy]') {
    Write-Host "Cancelled."
    exit 0
  }
}

if (Test-Path $Dest) {
  Remove-Item -Recurse -Force $Dest
}

New-Item -ItemType Directory -Force -Path $Dest | Out-Null

$include = @(
  "plugin.toml",
  "init.js",
  "panel.js",
  "context.js",
  "jobs.js",
  "stats.js",
  "themes.js",
  "rpc.js",
  "format.js",
  "locales",
  "README.md",
  "LICENSE",
  "AGENTS.md"
)

foreach ($name in $include) {
  $from = Join-Path $Source $name
  if (-not (Test-Path $from)) { continue }
  $to = Join-Path $Dest $name
  if (Test-Path $from -PathType Container) {
    Copy-Item -Recurse -Force $from $to
  } else {
    Copy-Item -Force $from $to
  }
}

Write-Host ""
Write-Host "Installed Oh My Rune to:"
Write-Host "  $Dest"
Write-Host ""
Write-Host "Next:"
Write-Host "  1. Keep @involvex/oh-my-gui enabled on your OpenCode server."
Write-Host "  2. Restart OpenCode (Rune) and trust the plugin when asked."
Write-Host "  3. Panel: /omg or Mod+Shift+G"
Write-Host "  4. Themes: Settings > Appearance > oh-my-rune: …"
Write-Host ""
