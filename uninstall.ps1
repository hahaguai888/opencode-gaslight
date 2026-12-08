#!/usr/bin/env pwsh
# opencode-gaslight uninstaller for OpenCode 2 (Windows).
#
#   powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
$ErrorActionPreference = "Stop"

$InstallDir = if ($env:OPENCODE_GASLIGHT_DIR) { $env:OPENCODE_GASLIGHT_DIR } else { Join-Path $HOME ".local\share\opencode-gaslight" }
$ConfigDir  = if ($env:OPENCODE_CONFIG_DIR)   { $env:OPENCODE_CONFIG_DIR }   else { Join-Path $HOME ".config\opencode" }
$CliJson    = Join-Path $ConfigDir "cli.json"

function Say($msg) { Write-Host "[gaslight] $msg" -ForegroundColor Cyan }

$patcher = Join-Path $InstallDir "scripts\cli-json.mjs"
if (Test-Path $patcher) {
  if (Get-Command node -ErrorAction SilentlyContinue) {
    node $patcher remove $CliJson
    Say "Removed plugin entry from $CliJson"
  } elseif (Get-Command bun -ErrorAction SilentlyContinue) {
    bun $patcher remove $CliJson
    Say "Removed plugin entry from $CliJson"
  } else {
    Say "node/bun not found; remove the opencode-gaslight entry from $CliJson manually"
  }
}

if (Test-Path $InstallDir) {
  Remove-Item -Recurse -Force $InstallDir
  Say "Removed $InstallDir"
}

Say "Uninstalled. Restart opencode to fully unload it."
