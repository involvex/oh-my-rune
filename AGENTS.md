# AGENTS.md

Rune Psychoscript (CommonJS) plugin: side panel + settings for `@involvex/oh-my-gui` DashboardRpc.

## Commands

- No build step. Rune loads `*.js` + `plugin.toml` directly (default entry `init.js`).
- Try: `opencode-desktop --plugin-dir D:\repos\opencode-plugins\oh-my-rune`
- Install: `.\install.ps1` or `./install.sh` → `%APPDATA%\rune-opencode\plugins\oh-my-rune\`
- Themes: Settings › Appearance › `oh-my-rune: …` (Console logs registration count)
- Types (optional, from opencode-rune checkout): `tsc --noEmit -p plugins/tsconfig.json` with this folder linked or copied under `plugins/`
- Verify: `bun …/opencode-rune-plugins/scripts/verify-plugin.ts D:\repos\opencode-plugins\oh-my-rune`

## Layout

```
plugin.toml
init.js
panel.js
context.js
jobs.js          # REST: /api/experimental/job + /api/experimental/automation
stats.js         # REST: /api/experimental/session/stats
themes.js
rpc.js           # DashboardRpc POST helper (context/agents/hooks/health/overview)
format.js
locales/en.json
```

## Conventions

- Plugin id is `oh-my-rune`. Server RPC id remains `oh-my-gui`.
- Window half only (`plugin.defineWindow`). No app half yet.
- CommonJS only: `require("./mod")` / `module.exports`. No ESM.
- Render callbacks must not yield; use `rpc.ensure` + `task.spawn` + `changed.Fire()`.
- Keep `@involvex/oh-my-gui` enabled on the OpenCode server this Rune window uses.

## Gotchas

- Rune does not load npm `./gui-experimental`. This folder is the UI.
- Current Rune ignores `*.luau`; the window entry must be `init.js`.
- From `init.js` use `./mod` or `@self/mod`; from sibling modules use `./peer`.
- RPC registrations are location-scoped: always pass `location[directory]`.
- Changing installed plugin files re-prompts trust (SHA-256).
- `AddPanel` uses `launcher: false` (like built-in terminal): the `session.panel`
  menu item is the single + / new-tab launcher row, otherwise Oh My GUI is listed twice.
- Jobs/Stats call OpenCode REST directly (`Server.RequestAsync` GET/POST/DELETE);
  REST returns `{ data }`, not the RPC `{ output }` envelope.

## Current work

Shipped **0.0.2**: Jobs tab (job list + automation run/pause/resume/delete) and
Stats tab (today/7d/30d) via REST; no server plugin changes needed.

## Learned preferences

- Prefer Context-tab parity with Oh My GUI before pills/titlebar.
- Themes via `ctx.AddTheme` (seeds), not Electron desktop-theme.json as-is.

## Learned workspace facts

- Sibling of `D:\repos\opencode-plugins\oh-my-gui`
- Guide: https://github.com/anomalyco/opencode-rune/blob/dev/crates/opencode-plugin-spec/docs/writing-a-plugin.md
