# AI-generated content

Content made with AI tools, as required by [LICENSE-ASSETS.md](../LICENSE-ASSETS.md) ("AI-generated content") and the
translation workflow in `CLAUDE.md`. One row per batch; "Editing" says how much a person changed the result.

| Date | Tool | Content | Editing |
|---|---|---|---|
| 2026-12-13 | Claude Code (Claude Opus 5.5) | `translations/strings.csv`: sample keys `ui.common.ok`, `ui.common.cancel`, `ui.common.loading` (both `zh_TW` and `en`), placeholders of the project skeleton | None |
| 2026-12-13 | Claude Code (Claude Opus 5.5) | `translations/strings.csv`: `ui.hud.turn`, `ui.demo.keys`, `ui.demo.map_error` (both `zh_TW` and `en`), Spec 001 demo HUD | None |
| 2026-12-13 | Claude Code (Claude Opus 5.5) | `translations/strings.csv`: `map.demo.station.name`, `map.demo.woods.name`, `map.demo.marsh.name`, `map.demo.ruins.name` (both `zh_TW` and `en`), Spec 002 demo map names (placeholders) | None; names confirmed by the owner |
| 2026-12-13 | Claude Code (Claude Opus 5.5) | `translations/strings.csv`: `ui.hud.health`, `ui.hud.attack_key`, `ui.hud.auto_target`, `ui.hud.on`, `ui.hud.off`, `ui.hud.melee_direction`, `ui.demo.combat_keys`, `combat.log.hit`, `combat.log.miss`, `combat.log.defeated`, `combat.log.player_defeated`, `combat.name.player`, `enemy.demo.raider.name`, `enemy.demo.brute.name` (both `zh_TW` and `en`), Spec 003 combat HUD and log | Owner changes: "HP" kept in Latin letters, the `zh_TW` name of `Brute`; texts confirmed by the owner |
| 2026-12-14 | Claude Code (Claude Opus 5.5) | `translations/strings.csv`: `combat.log.too_far`, `combat.log.blocked` (new) and `ui.demo.combat_keys` (changed), both `zh_TW` and `en`; `ui.hud.melee_direction` removed. Spec 003 shared selection | Texts confirmed by the owner on 2026-12-14 |
| 2026-12-15 | Claude Code | `translations/strings.csv`: `enemy.demo.scavenger.name` (Scavenger), Spec 006 | Owner confirmed the Traditional Chinese name |
| 2026-12-21 | Claude Code (Claude Opus 5.5) | `translations/strings.csv`: 83 Spec 007 rows (stamina and skill HUD, `ui.demo.skill_keys`, `combat.log.heal`, `skill.refused.*`, names and descriptions of 8 skills, 5 items and 3 monster descriptions, `catalog.*` screen labels and values, `personality.demo.*`), both `zh_TW` and `en`; 11 rows in `translations/glossary.md`; the shipped item entries of `data/catalog/items.json` (iron pipe, padded jacket, bandage, scrap metal, station key) | `zh_TW` texts proposed by Claude and confirmed by the owner on 2026-12-20 (`translations/drafts/007-data-layer.md`); English translated by Claude |
| 2026-12-31 | Codex | Spec 008 inventory.* and ui.demo.skill_keys in translations/strings.csv, both languages | Pending owner playtest |
| 2026-12-31 | Codex | Spec 008 equipment controls, iron pipe description and Pipe Sweep text in translations/strings.csv, both languages. Pipe Sweep in data/catalog/skills.json | Pending playtest |
| 2026-12-31 | Codex | Spec 008 inventory.pickup_hint and inventory.slot_hint in translations/strings.csv, both languages | Empty pack and slot guidance |
