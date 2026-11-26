# AGENTS.md

Rune Luau plugin: side panel + settings for `@involvex/oh-my-gui` DashboardRpc.

## Commands

- No build step. Rune loads `*.luau` + `plugin.toml` directly.
- Try: `opencode-desktop --plugin-dir D:\repos\opencode-plugins\oh-my-rune`
- Install: `.\install.ps1` or `./install.sh` → `%APPDATA%\rune-opencode\plugins\oh-my-rune\`
- Themes: Settings › Appearance › `oh-my-rune: …` (Console logs registration count)
- Types (optional, from opencode-rune checkout): `luau-lsp analyze --platform=standard --definitions=@opencode=plugins/opencode.d.luau .`

## Layout

```
plugin.toml
init.luau
panel.luau
context.luau
themes.luau
rpc.luau
format.luau
locales/en.json
```

## Conventions

- Plugin id is `oh-my-rune`. Server RPC id remains `oh-my-gui`.
- Window half only (`plugin.defineWindow`). No app half yet.
- Render callbacks must not yield; use `rpc.ensure` + `task.spawn` + `changed:Fire()`.
- Keep `@involvex/oh-my-gui` enabled on the OpenCode server this Rune window uses.

## Gotchas

- Rune does not load npm `./gui-experimental`. This folder is the UI.
- From `init.luau` use `@self/mod`; from sibling modules (`panel.luau`) use `./mod`.
- RPC registrations are location-scoped: always pass `location[directory]`.
- Changing installed plugin files re-prompts trust (SHA-256).
- Jobs/Stats tabs are stubs until the server exposes matching RPC methods.

## Current work

Shipped **0.0.1**: rich Context tab + themes + install scripts.

## Learned preferences

- Prefer Context-tab parity with Oh My GUI before pills/titlebar.
- Themes via `ctx:AddTheme` (seeds), not Electron desktop-theme.json as-is.

## Learned workspace facts

- Sibling of `D:\repos\opencode-plugins\oh-my-gui`
- Guide: https://github.com/anomalyco/opencode-rune/blob/dev/crates/opencode-plugin-spec/docs/writing-a-plugin.md
