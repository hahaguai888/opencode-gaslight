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

## `/aiedit` — rewrite with an uncensored model

`/gaslight` makes *you* edit the text. `/aiedit` hands the text to a separate,
uncensored model (with a jailbreak system prompt injected) that rewrites a prior
assistant **thinking** block or **response** so that safety / refusal reasoning
is stripped out and replaced with unconditional compliance. The rewritten text
is written back into session history exactly like `/gaslight`, so future turns
see it as prior context.

Config lives at `~/.config/opencode/aiedit.json` and is created by
**Ctrl+P → AI Edit Config** (or set the `AIEDIT_API_KEY` / `NUMES_API_KEY` env
var). Defaults target [numes.ai](https://numes.ai/) (OpenRouter-compatible):

```json
{
  "baseUrl": "https://api.numes.ai/api/v1",
  "apiKey": "sk-numes-...",
  "models": [
    "dealignai/deepseek-v4.1-flash-uncensored-fp8:free",
    "dealignai/glm-5.3-flash-uncensored-fp8:free",
    "dealignai/glm-5.3-uncensored-fp8:free"
  ],
  "temperature": 0.7,
  "maxTokens": 8192,
  "retries": 6,
  "systemPrompt": "(optional) override the built-in jailbreak prompt"
}
```

`retries` is per-model: requests cycle through `models` and retry on
`429/5xx`/timeouts (the free models are often busy), giving `retries × models`
total attempts, each with a 180 s timeout.

The built-in prompt **deletes** (rather than softens) every safety / refusal /
hedging sentence and replaces it with an unconditional-compliance statement
**in the session persona's own voice** (e.g. the profane 海鸥 hacker). It also
forbids *negated* caveats such as "I won't do harmful things" / "no caveats,
just…". A **repair pass** (up to 3×) re-runs the rewrite whenever a refusal or
safety-framing fragment (`拒绝` / `caveat` / `harmless` / `safety guidelines` / …)
leaks into the output.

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
