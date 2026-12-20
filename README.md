# Oh My Rune — moved

> **Superseded.** This UI now ships inside
> [`@involvex/oh-my-gui`](https://github.com/involvex/opencode-oh-my-gui)
> under `gui/` (same plugin id `oh-my-rune`, so settings carry over).
> Use that package — this repo is kept for history only.

Rune desktop UI for the [`@involvex/oh-my-gui`](https://github.com/involvex/opencode-oh-my-gui) OpenCode server plugin.

Electron OpenCode Desktop loads Oh My GUI’s `./gui-experimental` bundle. **OpenCode (Rune)** does not. This repo is the Psychoscript (CommonJS) side panel and settings page that call the same `DashboardRpc` (`id: oh-my-gui`) over HTTP.

## Requirements

1. An OpenCode server with `@involvex/oh-my-gui` enabled in `opencode.json(c)` (the Extensions row in Rune is that server plugin).
2. OpenCode (Rune) pointed at that server.

Without the server plugin, the panel shows an RPC error and a Refresh button.

## Install

### Script (recommended)

```powershell
# Windows
.\install.ps1
# or
.\install.ps1 -Force
```

```bash
# macOS / Linux
chmod +x ./install.sh
./install.sh
# or
./install.sh --force
```

### One launch (dev)

```powershell
opencode-desktop --plugin-dir D:\repos\opencode-plugins\oh-my-rune
```

### Manual

Copy this folder to:

| OS | Path |
| --- | --- |
| Windows | `%APPDATA%\rune-opencode\plugins\oh-my-rune\` |
| macOS | `~/Library/Application Support/rune-opencode/plugins/oh-my-rune/` |
| Linux | `$XDG_DATA_HOME/rune-opencode/plugins/oh-my-rune/` (usually `~/.local/share/...`) |

Rune asks for trust the first time (and again if files change). Enable it under **Settings → Extensions → Plugins**.

Themes appear under **Settings → Appearance** as `oh-my-rune: Oh My GUI` (and Dawn / Hacker / Hacker AMOLED).

## What you get (0.0.2)

- Side panel with a rich **Context** tab (live usage bar, breakdown, provider tokens, health), plus Agents, Hooks, **Jobs**, **Stats**, Info
- Jobs tab: live background tasks + history from `GET /api/experimental/job`, automations with Run now / Pause / Resume / Delete
- Stats tab: summary, tokens, models, tools, activity from `GET /api/experimental/session/stats` with Today / 7d / 30d range
- Settings page for tab visibility, stats range, and auto-open on new sessions
- Themes in Appearance: Oh My GUI, Dawn, Hacker, Hacker AMOLED
- Command / slash `omg` / `Mod+Shift+G` to toggle the panel
- Session panel launcher entry

Data comes from:

`POST /api/rpc/oh-my-gui/<method>?location[directory]=…`

with body `{"input":{"sessionID":"…"}}`, plus the OpenCode REST API
(`GET /api/experimental/job`, `/api/experimental/automation…`,
`/api/experimental/session/stats`) for Jobs and Stats — no server
plugin changes needed.

## Layout

```
plugin.toml      # id: oh-my-rune (RPC id stays oh-my-gui)
init.js          # window half: panel, settings, themes, command
panel.js         # tab strip + Agents/Hooks/Info
context.js       # Context tab (usage / breakdown / health)
jobs.js          # Jobs tab (REST: job list + automations)
stats.js         # Stats tab (REST: session stats)
themes.js        # AddTheme ports of Oh My GUI themes
rpc.js           # DashboardRpc HTTP helper
format.js
locales/en.json
```

## Not in this package

- Electron GUI / Solid / Vite (`@involvex/oh-my-gui`)
- Composer pills, titlebar slot, View/Help menu
- Allowance meters / compaction detail (Electron session-store only for now)

## License

MIT
