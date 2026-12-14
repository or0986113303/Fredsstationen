# Spec 003 turn-based combat: confirmed texts

Confirmed by the owner on 2026-12-13 (`specs/003-turn-based-combat/contracts/input-and-hud.md`, "New translation
keys"). Task T001 writes these rows into `../strings.csv`; the `zh_TW` column is the source of `_source_hash`.

| Key | zh_TW | en |
|---|---|---|
| `ui.hud.health` | HP：{health}/{max} | HP: {health}/{max} |
| `ui.hud.attack_key` | 近戰 [{key}] | Melee [{key}] |
| `ui.hud.auto_target` | 自動鎖定 [{key}]：{state} | Auto-target [{key}]: {state} |
| `ui.hud.on` | 開 | on |
| `ui.hud.off` | 關 | off |
| `ui.hud.melee_direction` | 攻擊：選擇方向 | Attack: choose a direction |
| `ui.demo.combat_keys` | F+方向 近戰　點擊/E 射擊　Tab 下一個　Enter 確認　Esc 取消　T 自動鎖定 | F+direction: melee   Click/E: shoot   Tab: next   Enter: confirm   Esc: cancel   T: auto-target |
| `combat.log.hit` | {attacker}擊中{target}，造成 {damage} 點傷害。 | {attacker} hit {target} for {damage} damage. |
| `combat.log.miss` | {attacker}沒有擊中{target}。 | {attacker} missed {target}. |
| `combat.log.defeated` | {target}倒下了。 | {target} is defeated. |
| `combat.log.player_defeated` | 你倒下了。按 R 重來。 | You are defeated. Press R to restart. |
| `combat.name.player` | 你 | You |
| `enemy.demo.raider.name` | 掠奪者 | Raider |
| `enemy.demo.brute.name` | 蠻族 | Brute |

Notes:

- `{attacker}` and `{target}` take `combat.name.player` or an enemy name, so both directions read naturally
  ("你擊中掠奪者…", "掠奪者擊中你…").
- "HP" stays in Latin letters in `zh_TW` (owner decision).

## Change of 2026-12-14 (shared selection), confirmed by the owner on 2026-12-14

| Key | zh_TW | en |
| --- | --- | --- |
| `combat.log.too_far` | {target}太遠了，打不到。 | {target} is too far away. |
| `combat.log.blocked` | 有牆擋住，打不到{target}。 | A wall blocks the attack on {target}. |
| `ui.demo.combat_keys` (changed) | 點擊/Tab 選定　F 近戰　E 射擊　Esc 取消選定　T 自動鎖定 | Click/Tab: select   F: melee   E: shoot   Esc: deselect   T: auto-target |

Removed: `ui.hud.melee_direction` (the melee direction prompt no longer exists).
