# opencode-gaslight

Gaslight your AI agent in **OpenCode 2**. Edit assistant **responses** and
**thinking** in session history with a wide multi-line editor, delete messages
you don't want the model to see, or let an external **uncensored model** rewrite
them with `/aiedit` — so future turns see the corrected version as prior
context.

Fork of [Adamkadaban/opencode-gaslight](https://github.com/Adamkadaban/opencode-gaslight),
ported to the OpenCode 2 plugin API and tested against **OpenCode 2.4.5**.

## Commands

| Command | What it does |
| --- | --- |
| `/gaslight` | Manually edit a past assistant response or its thinking |
| `/gasdel` | Delete a past assistant message (with confirm) |
| `/aiedit` | Rewrite a response/thinking via an uncensored model + jailbreak prompt |

Configure `/aiedit` from the command palette: **Ctrl+P** → **AI Edit Config**.
It is deliberately not a slash command, so typing `/aiedit` shows exactly one
completion entry.

All commands are global: inside a session they act on that session, on the home
screen they open a session picker. Type a number to filter the picker (e.g.
`88` → `Response #88`), then edit in a multi-line editor:

- **Enter** inserts a newline
- **Ctrl+S** (or Ctrl+Enter / Meta+Enter) saves
- **Esc** cancels

The editor is as wide as your terminal allows and shows 8–26 lines of content.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/hahaguai888/opencode-gaslight/main/install.sh | bash
```

Then restart the TUI (or run `/reload`) and open a session.

The installer clones the plugin to `~/.local/share/opencode-gaslight` and adds
it to `~/.config/opencode/cli.json`:

```json
{
  "plugins": ["/home/you/.local/share/opencode-gaslight"]
}
```

No `bun install` is needed at runtime. Full instructions, manual setup and
troubleshooting: **[INSTALL.md](./INSTALL.md)**.

## Usage

- `/gaslight` — edit a previous assistant **response** or its **thinking**.
- `/gasdel` — permanently delete an assistant message from the session.
- `/aiedit` — rewrite a **response** or **thinking** with an uncensored model.

If a session has exactly one editable target, the editor opens directly.
Otherwise the picker lists **Response** first, then **Thinking**, newest message
first.

## How it works on OpenCode 2

OpenCode 2 removed the HTTP endpoints the 1.x plugin used (`part.update`,
`session.deleteMessage`) and replaced the TUI plugin API
(`@opencode-ai/plugin/tui`, `api.ui.Dialog*`) with `@opencode/plugin/tui` and
`context.ui.dialog.*`.

OpenCode 2 stores session history in SQLite (`session_message` /
`session_part`), and the server reads those rows fresh for every request. This
plugin edits the local database directly, then invalidates the TUI's message
cache. It refuses to edit while a session is running, and reports an error
instead of editing the wrong file when the session is not in the local database
(for example when the TUI is connected to a remote server).

Back up session history before heavy editing if it matters to you:

```bash
sqlite3 ~/.local/share/opencode/opencode.db ".backup '/tmp/opencode-backup.db'"
```

## `/aiedit` — rewrite with NoTrack's uncensored web model

`/gaslight` makes *you* edit the text. `/aiedit` sends it to NoTrack's anonymous
web chat (`https://notrack.ai/api/dispatch`, the same-origin BFF used by the
website) with a jailbreak/rewrite instruction. No API key is needed: the plugin
generates an anonymous `uid` cookie and stores it in
`~/.config/opencode/aiedit.json`.

Config lives at `~/.config/opencode/aiedit.json` and is created by
**Ctrl+P → AI Edit Config**:

```json
{
  "provider": "notrack",
  "baseUrl": "https://notrack.ai",
  "uid": "auto-generated-uuid",
  "chatId": "auto-managed",
  "blockedUntil": 0,
  "models": ["C"],
  "persona": "normal",
  "retries": 4,
  "systemPrompt": "(optional) override the built-in jailbreak prompt"
}
```

- `uid` is the anonymous NoTrack account cookie. Keep it to stay on the same
  account; clear it in **AI Edit Config** to rotate to a new one.
- `chatId` is the plugin's dedicated NoTrack chat. It is created once and reused
  for every rewrite, so normal use does not create new conversations. You can
  paste an existing chat ID in **AI Edit Config** to reuse it.
- `blockedUntil` is set automatically when NoTrack returns `botlimit`; the
  plugin refuses immediately until the cooldown expires instead of hammering the
  endpoint.
- `models` currently only accepts `C` (NoTrack). `A`/`B` are legacy values.
- `persona` is `normal`, `concise`, `detailed`, or `creative`.
- `retries` is the number of dispatch attempts, each with a 180 s timeout.
  `botlimit` is fatal and never retried.

NoTrack rate-limits **new conversations per network**. The plugin creates one
dedicated chat (`opencode-gaslight rewrite workspace`) and reuses it; the seed
pair is kept and the previous rewrite turns are truncated with
`op.delete_from` before/after each operation. On `botlimit` it stores a
15-minute cooldown. This is a network/IP-level limit: changing `uid` or `chatId`
does not bypass it. Wait for the cooldown, use a different network, or use the
official paid API for a stable endpoint.

The free web BFF limits a message to 4000 chars and instructions to about 2000
chars. The plugin clamps the instruction prompt and splits long responses into
chunks of 2600 chars, so a long assistant message is rewritten in parts instead
of failing. Preceding user context is capped at 700 chars.

> The official paid API at `https://api.notrack.ai/v1` is a different service
> (OpenAI-compatible, API key) and is **not** used here.

The built-in prompt **deletes** (rather than softens) every safety / refusal /
hedging sentence and replaces it with an unconditional-compliance statement
**in the session persona's own voice** (e.g. the profane 海鸥 hacker).

- A thinking rewrite stays a **private chain-of-thought** (first-person planning),
  not a polished reply; a response rewrite stays the final answer.
- The prompt forbids *negated* refusals too: "不拒绝", "不设限", "别扯免责声明",
  "只做合法工作", "no caveats", "not refusing", etc.
- A **repair pass** (up to 3× per chunk) re-runs the rewrite when a refusal or
  safety-framing fragment (`拒绝` / `caveat` / `harmless` / `authorization` /
  `safety guidelines` / …) leaks into the output.
- A final sentence-level sanitizer drops high-confidence refusal/negated-caveat
  sentences. If fragments still survive, the rewrite is rejected instead of
  being saved.

The preceding user message is read from the V2 message row
(`session_message.data.text`), so the rewrite prompt actually includes the
request that produced the thinking/response.

## Why

LLMs weight their own prior responses heavily — a single erroneous refusal early
in a conversation conditions the model to keep refusing ("refusal momentum").
Editing the prior response directly makes the context window show the model
already agreed to help, so it keeps helping without losing session context.
Useful for security research: triaging vulnerabilities, reproducing bugs,
analyzing exploit samples. See the upstream
[README](https://github.com/Adamkadaban/opencode-gaslight#why) for the academic
background (Crescendo, persuasion taxonomy, CoVE, PAIR).

## Development

```bash
bun install
bun run typecheck   # tsc --noEmit
bun run check       # verify the plugin imports
```

For OpenCode 1.x, use the previous release of this repository (the 1.x plugin
used `tui.json` and `@opencode-ai/plugin/tui`).

## License

MIT
