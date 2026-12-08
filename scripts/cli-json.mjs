#!/usr/bin/env node
// Cross-platform helper to add/remove this plugin in OpenCode 2's
// ~/.config/opencode/cli.json (idempotent, preserves all other keys).
//
//   node scripts/cli-json.mjs <add|remove> <path-to-cli.json> [spec]
//
// `spec` is only used for `add`, e.g. "/home/you/.local/share/opencode-gaslight".
import { readFileSync, writeFileSync, mkdirSync } from "node:fs"
import { dirname } from "node:path"

const MATCH = "opencode-gaslight"
const [mode, file, rawSpec] = process.argv.slice(2)

if (!mode || !file || (mode !== "add" && mode !== "remove")) {
  console.error("usage: cli-json.mjs <add|remove> <path-to-cli.json> [spec]")
  process.exit(2)
}

let cfg = {}
try {
  // Strip a possible UTF-8 BOM (Windows editors / PowerShell may add one).
  cfg = JSON.parse(readFileSync(file, "utf8").replace(/^\uFEFF/, ""))
} catch {
  cfg = {}
}
if (typeof cfg !== "object" || cfg === null || Array.isArray(cfg)) cfg = {}
if (!Array.isArray(cfg.plugins)) cfg.plugins = []

cfg.plugins = cfg.plugins.filter((plugin) => {
  const spec = Array.isArray(plugin) ? plugin[0] : plugin
  return !String(spec).includes(MATCH)
})

if (mode === "add") {
  if (!rawSpec) {
    console.error("error: add requires a spec argument")
    process.exit(2)
  }
  cfg.plugins.push(rawSpec)
}

mkdirSync(dirname(file), { recursive: true })
writeFileSync(file, JSON.stringify(cfg, null, 2) + "\n")
