# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]

**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.
It is the Fredsstationen override of the Spec Kit 1.5.0 built-in plan template (ported from fin_chart's override:
Design Delta and the project defaults). Merge upstream changes by hand after a Spec Kit upgrade.

## Summary

[Extract from feature spec: primary requirement + technical approach from research]

**Game Design Pillar(s)**: [which pillar(s) of the constitution this feature serves]

## Technical Context

<!--
  ACTION REQUIRED: Replace the content in this section with the technical details
  for this feature. The defaults below describe the project; keep them unless the
  feature changes them.
-->

**Language/Version**: GDScript, Godot 4.7.x (C# only with a justification, Constitution IV)

**Primary Dependencies**: Godot engine [+ plugins under `addons/` with their reason, Constitution IV]

**Storage**: game data in `data/` (Resource / JSON); saves split into permanent data, map state and runtime state
(Constitution V) [new data files, save fields or N/A]

**Testing**: GdUnit4 headless (`tests/`) for `scripts/core/` and scene tests; the checks listed in `CLAUDE.md`

**Target Platform**: Windows desktop [other export targets or N/A]

**Project Type**: game (Godot, single project)

**Performance Goals**: [domain-specific, e.g., a turn resolves in under 16 ms with 50 actors on a map, or N/A]

**Constraints**: [domain-specific, e.g., deterministic with a fixed seed, no real-time input]

**Scale/Scope**: [systems, scenes, data files affected]

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Status |
| --- | --- | --- |
| I. Design First | Spec exists on branch `NNN-slug` (created from an up-to-date `develop`) and names its pillar(s); Design Delta below is complete; design confirmed by the owner before implementation | [pass / fail + reason] |
| II. Testability First | Rules live in pure GDScript under `scripts/core/`; every requirement, scenario and success criterion has a planned automated test (GdUnit4 unit or headless scene test); node scripts stay thin; what cannot be automated is listed with the reason; tooling changes in `tools/` have `unittest` tests with fakes; playtests only supplement | [pass / fail + reason; not automatable: item → reason, or "none"] |
| III. Never Weaken Checks | No planned test removal, assertion loosening, lint relaxation, language-check widening or hook bypass | [pass / fail + reason] |
| IV. Minimal Plugins | Core systems are our own; each new plugin is peripheral, supports Godot 4.7.x, has a redistributable licence and a stated reason | [pass / N/A] |
| V. Data-Driven, Reproducible | No hard-coded game values (data in `data/`); systems talk through signals; randomness uses a seeded RNG; save data assigned to its layer | [pass / fail + reason] |
| VI. English Files, Keyed Text | All new files English; player-facing text by key with CSV rows in `translations/`; no CJK outside `translations/` | [pass / fail + reason] |

## Design Delta

*GATE: Required. Compare this plan with the current design before Phase 0 and update after Phase 1.*

**Compared documents**: `specs/architecture.md` (created by the first spec), [related `specs/NNN-*/` documents]

| Area | Current design | This plan | Implementation impact |
| --- | --- | --- | --- |
| Systems (`scripts/core/`) | [what exists] | [what changes] | [files and classes added / changed / removed] |
| Scenes and nodes | | | [scenes, node scripts, autoloads] |
| Flows and signals | | | [signals added / changed / removed] |
| Data files (`data/`) | | | [new resources or fields] |
| Saved data | | | [layer, new fields, format changes, compatibility with existing saves] |
| Translation keys | | | [new keys] |

**Conflicts with the current design**: [none | each conflict with its justification]

**`specs/architecture.md` update required**: [yes: sections to update | no]

## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/           # Phase 1 output (/speckit-plan command)
├── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
├── legacy-design.md     # Constitution "Dual Design Documents"
└── format-comparison.md # Constitution "Dual Design Documents"
```

### Source Code (repository root)
<!--
  ACTION REQUIRED: Keep only the directories this feature touches and name the
  real files. The layout is described in README.md "Planned directory layout".
-->

```text
scripts/
├── core/          # pure game rules, no node dependencies (unit-tested headless)
└── nodes/         # presentation and input scripts attached to nodes
scenes/            # world/, maps/, ui/, actors/, demo/
data/              # items, skills, monsters, recipes, quests, map settings
translations/      # key-based CSV (zh_TW, en), glossary, drafts/
addons/            # plugins (Constitution IV)
tests/             # GdUnit4 tests, mirroring scripts/
```

**Structure Decision**: [Document the files this feature adds or changes]

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., new plugin] | [current need] | [why our own code is insufficient] |
