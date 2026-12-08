# Provider marks

These SVGs identify the products reported by Quota AXI. The marks belong to their respective owners.

- **Claude, Cursor, Copilot, Grok, Kimi, Z.AI, Antigravity, Alibaba, OpenCode Go, Command Code, MiniMax, MiMo, DeepSeek, OpenRouter, ElevenLabs, Devin, and Muse:** unchanged monochrome SVGs from [CodexBar's `Sources/CodexBar/Resources` at `fb5adb1a`](https://github.com/steipete/CodexBar/tree/fb5adb1a53ef4e30bb6e76405c470d92de2103ac/Sources/CodexBar/Resources). Files were renamed to Quota AXI provider IDs. See `CodexBar-LICENSE.txt` and `LobeIcons-LICENSE.txt`.
- **Codex:** terminal glyph path from [CodexBar's `docs/logos/codex.svg` at the same revision](https://github.com/steipete/CodexBar/blob/fb5adb1a53ef4e30bb6e76405c470d92de2103ac/docs/logos/codex.svg), sourced from [Lobe Icons](https://github.com/lobehub/lobe-icons). The backdrop and gradient were omitted for template tinting; the glyph geometry is unchanged.
- **Higgsfield:** static mark path from [Higgsfield's public header](https://higgsfield.ai/) (`hf-logo__glyph`), retrieved Dec 7, 2026. The animated reveal mask and site styles were omitted; path geometry is unchanged.

`quota-refreshing.svg` and `quota-unknown.svg` are app status glyphs, not provider trademarks. They are unchanged copies of `QuotaMenuRefreshing.svg` and `QuotaMenuUnknown.svg` from the original Quota Mac Asset Kit. Only the production glyphs and Finder icon are needed to package the app.

The native panel renders the marks as appearance-adaptive templates. It does not fetch assets at runtime.

## Native interface

The cards, switcher, and menu presentation under `Sources/QuotaAXIMenu/CodexBarUI/` adapt [CodexBar’s SwiftUI and AppKit sources at `fb5adb1a`](https://github.com/steipete/CodexBar/tree/fb5adb1a53ef4e30bb6e76405c470d92de2103ac/Sources/CodexBar). The app ships the [upstream MIT notice](CodexBar-LICENSE.txt). Quota readings, account handling, and provider discovery remain owned by the Quota AXI CLI.
