# Installation & Deployment

`opencode-gaslight` is an [OpenCode 2](https://opencode.ai) **TUI plugin**. It is
loaded locally from a cloned directory registered in
`~/.config/opencode/cli.json` — there is no build step and no `bun install`
required at runtime. OpenCode resolves `@opencode/plugin/tui` itself, and the
plugin uses Bun's built-in `bun:sqlite` for local session history.

## Requirements

| Tool | Version | Notes |
| --- | --- | --- |
| [opencode](https://opencode.ai) | `>= 2.0.0` | tested with `2.4.5` |
| git | any | to clone/update the plugin |
| node or bun | any | only used by the installer to edit `cli.json` |

The plugin itself does not need `node_modules`. If you want to develop or
typecheck it, run `bun install` (or `npm install`) in the plugin directory.

---

## Quick install

### Linux / macOS

```bash
curl -fsSL https://raw.githubusercontent.com/hahaguai888/opencode-gaslight/main/install.sh | bash
```

Or clone first and inspect it (recommended):

```bash
git clone https://github.com/hahaguai888/opencode-gaslight.git
cd opencode-gaslight
bash install.sh
```

### Windows (PowerShell)

```powershell
git clone https://github.com/hahaguai888/opencode-gaslight.git
cd opencode-gaslight
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

What the installer does (all platforms):

1. Clones the repo to `~/.local/share/opencode-gaslight` (or `git pull` if it
   already exists).
2. Adds the plugin directory to `~/.config/opencode/cli.json` under `plugins`
   (idempotent — safe to re-run).
3. Does **not** run `bun install`: the runtime has no package dependencies.

Restart the TUI afterwards (or run `/reload`).

---

## Manual install

```bash
git clone https://github.com/hahaguai888/opencode-gaslight.git ~/.local/share/opencode-gaslight
```

Then add the plugin directory to `~/.config/opencode/cli.json`:

```json
{
  "plugins": [
    "/home/you/.local/share/opencode-gaslight"
  ]
}
```

Windows paths use forward slashes:

```json
{
  "plugins": [
    "C:/Users/you/.local/share/opencode-gaslight"
  ]
}
```

`cli.json` is the **CLI/TUI-only** plugin list. Do not confuse it with
`opencode.json` (server config) or the OpenCode 1.x `tui.json` file, which is
no longer used.

---

## Verify

```bash
opencode plugin list
# ID  VERSION  SOURCE
# -   local    /home/you/.local/share/opencode-gaslight
```

Inside the TUI, type `/` and you should see:

- `/gaslight`
- `/gasdel`
- `/aiedit`

The **AI Edit Config** command is palette-only: press `Ctrl+P`, type
`AI Edit Config`, and press Enter.

Enable debug logging to confirm the plugin loaded:

```bash
opencode --log-level DEBUG
```

---

## Usage notes

- `/gaslight` — edit a previous assistant response or its thinking in a wide
  multi-line editor. **Enter** inserts a newline, **Ctrl+S** (or Ctrl+Enter /
  Meta+Enter) saves, **Esc** cancels.
- `/gasdel` — permanently delete an assistant message from the session.
- `/aiedit` — rewrite a response/thinking through NoTrack's anonymous web chat.
- The editor is local-only: it edits the SQLite database of the OpenCode server
  running on this machine. A TUI connected to a remote server reports an error
  instead of touching the wrong database.
- The plugin refuses to edit while a session is running.

Back up session history before heavy editing if it matters to you:

```bash
sqlite3 ~/.local/share/opencode/opencode.db ".backup '/tmp/opencode-backup.db'"
```

---

## Configure `/aiedit`

`/aiedit` rewrites a prior thinking/response through **NoTrack's anonymous web
chat** (`https://notrack.ai/api/dispatch`). No API key is required; the plugin
generates a `uid` cookie and persists it. Open `Ctrl+P` → **AI Edit Config**, or
edit `~/.config/opencode/aiedit.json` directly:

```json
{
  "provider": "notrack",
  "baseUrl": "https://notrack.ai",
  "uid": "auto-generated-uuid",
  "models": ["C"],
  "persona": "normal",
  "retries": 4,
  "systemPrompt": "(optional) override the built-in jailbreak prompt"
}
```

- Keep `uid` to stay on the same anonymous NoTrack account; clear it to rotate.
- `models` currently only accepts `C` (NoTrack).
- `persona`: `normal`, `concise`, `detailed`, or `creative`.
- `retries`: dispatch attempts, 180 s timeout each.

The free web BFF allows 4000 chars per message and about 2000 chars of
instructions. The plugin clamps instructions and splits long responses into
2600-char chunks. The official paid API (`https://api.notrack.ai/v1`, API key)
is a different service and is not used by this plugin.

---

## Updating

```bash
git -C ~/.local/share/opencode-gaslight pull --ff-only
```

Or simply re-run `install.sh` / `install.ps1` — both are idempotent.

Restart the TUI or run `/reload` after updating.

---

## Troubleshooting

- **Commands don't appear** — run `opencode plugin list` and check that
  `~/.config/opencode/cli.json` contains the plugin directory; restart the TUI
  or run `/reload`.
- **`/aiedit` completion shows extra entries** — with the current version it
  should show a single `/aiedit`. The config command lives in the `Ctrl+P`
  palette, not in slash completion.
- **`/aiedit` fails with 429/5xx** — NoTrack's free queue is busy or rate-limited;
  the plugin retries according to `retries`. Wait and try again.
- **`/aiedit` fails with "Too many new conversations from your network"** —
  NoTrack rate-limits new anonymous chats per network. Wait a few minutes
  before retrying; the plugin cannot bypass this server-side limit.
- **`/aiedit` says "Rewrite still contains refusal fragments"** — the model
  kept a refusal even after the repair/sanitizer passes. The rewrite is **not**
  saved; run `/aiedit` again. If it keeps happening, lower the custom
  `systemPrompt` or wait for a less loaded model.
- **`/aiedit` says "refused instructions: too_long"** — lower the custom
  `systemPrompt`. The built-in prompt is clamped to about 1950 chars.
- **`/aiedit` says "input limit"** — the prompt exceeded NoTrack's 4000-char
  limit. The plugin chunks long responses automatically; a very long custom
  system prompt or context can still push a chunk over the limit.
- **`/aiedit` returns an empty answer** — NoTrack may be overloaded; try again
  or increase `retries`.
- **Editing says "No OpenCode database found"** — the TUI is probably connected
  to a remote server, or the server uses a non-default data directory. Set
  `OPENCODE_DB` or `XDG_DATA_HOME` to point at the right database.
- **Editing says "Message not found in this session"** — the local database does
  not contain this session (remote server), or the session was changed
  concurrently.
- **After `git pull`** — restart the TUI or run `/reload`.

---

## Uninstall

```bash
# Linux / macOS
curl -fsSL https://raw.githubusercontent.com/hahaguai888/opencode-gaslight/main/uninstall.sh | bash
```

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

This removes the `cli.json` entry and the cloned directory. Your
`~/.config/opencode/aiedit.json` config is left untouched.
