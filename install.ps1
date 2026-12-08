#!/usr/bin/env pwsh
# opencode-gaslight installer for OpenCode 2 (Windows).
# Clones/updates the plugin and registers it in cli.json.
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#
# Overrides: $env:OPENCODE_GASLIGHT_DIR, $env:OPENCODE_CONFIG_DIR
$ErrorActionPreference = "Stop"

$RepoUrl    = "https://github.com/hahaguai888/opencode-gaslight.git"
$InstallDir = if ($env:OPENCODE_GASLIGHT_DIR) { $env:OPENCODE_GASLIGHT_DIR } else { Join-Path $HOME ".local\share\opencode-gaslight" }
$ConfigDir  = if ($env:OPENCODE_CONFIG_DIR)   { $env:OPENCODE_CONFIG_DIR }   else { Join-Path $HOME ".config\opencode" }
$CliJson    = Join-Path $ConfigDir "cli.json"

function Say($msg) { Write-Host "[gaslight] $msg" -ForegroundColor Cyan }
function Die($msg) { Write-Host "[gaslight] ERROR: $msg" -ForegroundColor Red; exit 1 }

if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Die "git is required" }

# 1. Clone or update
if (Test-Path (Join-Path $InstallDir ".git")) {
  Say "Updating existing clone at $InstallDir"
  git -C $InstallDir pull --ff-only
} elseif (Test-Path $InstallDir) {
  $Backup = "$InstallDir.bak.$([DateTimeOffset]::Now.ToUnixTimeSeconds())"
  Say "Existing non-git directory found; moving it to $Backup"
  Move-Item -Path $InstallDir -Destination $Backup
  Say "Cloning to $InstallDir"
  git clone --depth 1 $RepoUrl $InstallDir
} else {
  Say "Cloning to $InstallDir"
  git clone --depth 1 $RepoUrl $InstallDir
}

# 2. Register the plugin in cli.json. No bun install is needed at runtime.
$Runner = $null
if (Get-Command node -ErrorAction SilentlyContinue) {
  $Runner = "node"
} elseif (Get-Command bun -ErrorAction SilentlyContinue) {
  $Runner = "bun"
} else {
  Die "node or bun is required to edit $CliJson. Add this manually:`n{`n  `"plugins`": [`"$($InstallDir -replace '\\','/')`"]`n}"
}

Say "Registering plugin in $CliJson"
$Spec = $InstallDir -replace '\\', '/'
& $Runner (Join-Path $InstallDir "scripts\cli-json.mjs") add $CliJson $Spec

Say "Done. Restart the TUI (or run /reload), then open a session."
Say "Commands: /gaslight, /gasdel, /aiedit - config: Ctrl+P -> AI Edit Config"
