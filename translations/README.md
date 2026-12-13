# Translations

The only place in the repository where CJK text is accepted (see `CLAUDE.md`, "Response Language"). Player-facing
text everywhere else is referenced by key.

## Files

| File | Content |
|---|---|
| `strings.csv` | Every player-facing string, one row per key, imported by Godot as translations |
| `glossary.md` | Fixed translations of names and terms; follow it when translating |
| `drafts/` | The owner's Chinese drafts of dialogue and quest text (Godot skips this folder through `.gdignore`) |

## `strings.csv`

```
keys,zh_TW,en,_source_hash
ui.common.ok,<Chinese>,OK,20db9f87b860
```

- `keys`: lowercase, dot-separated, from general to specific: `<area>.<screen or system>.<name>`, for example
  `ui.common.ok`, `item.potion.name`, `quest.q001.title`, `dialogue.<npc>.<node>`.
- `zh_TW`: the source text, written by the owner. Fallback locale during development (`project.godot`,
  `locale/fallback`).
- `en`: translated from `zh_TW`. AI-translated rows are recorded in `assets/AI_CONTENT.md`.
- `_source_hash`: the first 12 hexadecimal digits of the SHA-256 of the UTF-8 `zh_TW` text the `en` text was
  translated from. When `zh_TW` changes and the hash no longer matches, the English is out of date. Godot skips
  columns whose name starts with `_`, so the hash is never a locale.

Godot generates `strings.<locale>.translation` when it imports the CSV; those files are not committed
(`.gitignore`), so run the import once after a clone (`godot --headless --import`).

The language check of repository files (TODO stage 4) will compare the hashes, report missing English and keys used
in code but missing here.
