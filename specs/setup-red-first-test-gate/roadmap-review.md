# Roadmap review worksheet

Source: TODO.md Stage 5 and specs/architecture.md after the catalog merge. These are
roadmap entries, with no numbered spec folders yet. This worksheet is preparatory.
The owner retained the existing roles and deferred native validation pending Hub support.

After T05 Claude checks the architecture and dependencies. Codex performs the first review
and proposes tests. Antigravity independently reviews the same revision and checks acceptance
and risk. For each topic record the source revision, independent findings, proposed disposition,
owner decisions where needed and private receipt references. Do not start product branches.

| Topic | Dependency or scope to verify | Proposed acceptance probe | Native decision |
|---|---|---|---|
| 008 Inventory and equipment | Reuse catalog IDs, weights, stacks and weapon skills. Evaluate GLoot and revisit attack and sight ranges. | Equip, swap and unequip at the weight limit. Verify skill availability and refusal without consuming an extra turn. | Pending |
| 009 Respawn and permanent flags | Define persistent item and event IDs before map reset. Keep combat and wandering randomness independent. | Revisit a reset map twice with the same seed. Check ordinary respawns and no duplicate permanent pickup. | Pending |
| 010 Procedural maps | Keep stable map IDs, linked exits and reachable spawns across regeneration. | Replay a seed and traverse all exits both ways. Check preserved flags from 009. | Pending |
| 011 Survival | Define the ordering of hunger, thirst, fatigue and bleeding against existing stamina and cooldown updates. | Compare wait, move, attack and denied action. Only spent turns advance survival. | Pending |
| 012 Base building | Define structure ownership across map resets and resource consumption from inventory. | Reject occupied cells without losing materials. Verify a valid build persists under the agreed reset rule. | Pending |
| 013 Quests | Coordinate permanent events, inventory and translated dialogue keys. Evaluate dialogue tools with both locales. | Resume a side quest after respawn and verify rewards are issued once. | Pending |
| 014 Save and load | Partition flags, map state and runtime state including both random streams, cooldowns and transit. | Round-trip during pursuit, recompute visibility and compare the next actions with uninterrupted play. | Pending |
| 015 UI and HUD | Keep a single input owner for inventory, map, catalog and targeting at the existing viewport. | Switch locales, check long labels, and dismiss overlays without spending a turn or losing focus. | Pending |

The separate unnumbered third-reviewer backlog item overlaps this integration.
Reconcile its remaining review points and cost controls after live verification. Keep it open meanwhile.
