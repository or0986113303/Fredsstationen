# Spec 007 texts

Proposed by Claude, confirmed by the owner on 2026-12-20. Task T003 moves them into `strings.csv`.

## HUD and messages

| Key | zh_TW |
| --- | --- |
| `ui.hud.stamina` | 體力：{stamina}/{max} |
| `ui.hud.skill` | [{key}] {name}（{cost}） |
| `ui.hud.skill_wait` | [{key}] {name}（{cost}）等待 {turns} |
| `ui.demo.skill_keys` | 1-9 技能　C 圖鑑 |
| `combat.log.heal` | {target}恢復了 {healed} 點 HP。 |
| `skill.refused.cooldown` | {name}還不能使用，剩餘 {turns} 回合。 |
| `skill.refused.stamina` | 體力不足，無法使用{name}。 |
| `skill.refused.full_health` | HP 已滿。 |
| `skill.refused.no_target` | 請先選定目標。 |

## Skills

| Id | Name | Description |
| --- | --- | --- |
| `melee` | 近戰 | 攻擊相鄰的敵人。 |
| `ranged` | 射擊 | 攻擊遠處的敵人。 |
| `heavy_strike` | 重擊 | 用力一擊，造成較高的傷害。 |
| `first_aid` | 急救 | 處理傷口，恢復 HP。 |
| `blast` | 爆破 | 炸傷目標和周圍的敵人。 |
| `raider_strike` | 劈砍 | 掠奪者的近身攻擊。 |
| `brute_strike` | 重拳 | 蠻族的近身攻擊。 |
| `scavenger_strike` | 抓擊 | 拾荒者的近身攻擊。 |

## Items

| Id | Name | Description |
| --- | --- | --- |
| `iron_pipe` | 鐵管 | 沉重的鐵管，可以用來重擊。 |
| `padded_jacket` | 厚棉外套 | 能稍微減輕受到的傷害。 |
| `bandage` | 繃帶 | 用來包紮傷口。 |
| `scrap_metal` | 廢金屬 | 還能再利用的金屬碎片。 |
| `station_key` | 車站鑰匙 | 一把舊車站的鑰匙。 |

## Monsters (names unchanged)

| Id | Description |
| --- | --- |
| `raider` | 見人就搶，受重傷時會逃跑。 |
| `brute` | 守在原地，被攻擊後絕不退縮。 |
| `scavenger` | 四處遊蕩，被攻擊後會逃跑。 |

## Catalog

| Group | zh_TW, in order |
| --- | --- |
| Title and groups: catalog, items, skills, monsters | 圖鑑、物品、技能、怪物 |
| Skill fields: effect, cost, cooldown, range, accuracy, minimum damage, maximum damage, radius, minimum healing, maximum healing | 效果、體力消耗、冷卻回合、射程、命中率、最小傷害、最大傷害、範圍半徑、最小治療量、最大治療量 |
| Monster fields: glyph, maximum health, defense, evasion, skills, sight range, personality, initiative | 地圖符號、最大 HP、防禦、閃避、技能、視野、性格、主動性 |
| Item fields: category, weight, largest stack, permanent, defense bonus, evasion bonus, performed skill | 類別、重量（克）、堆疊上限、永久保留、防禦加成、閃避加成、使用效果 |
| Effects: damage, heal | 傷害、治療 |
| Categories: weapon, armor, consumable, material, key item | 武器、防具、消耗品、材料、關鍵物品 |
| Initiatives: high, medium, low | 高、中、低 |
| Yes, no, world default | 是、否、世界預設 |
| Personalities: steadfast, cautious, timid | 堅定、謹慎、膽小 |
