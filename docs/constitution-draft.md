# Fredsstationen Project Principles (Constitution Draft)

> **Superseded** on 2026-12-13 by the constitution 1.0.0 in `.specify/memory/constitution.md`, generated from this
> draft with `/speckit-constitution`. Kept for history; change the constitution, not this file.

> Purpose: the Spec Kit constitution. After `specify init --here`, move this content to
> `.specify/memory/constitution.md`, or let the AI agent generate the official version from it with
> `/speckit-constitution`.
> Version: 0.2 (draft; 0.1 was the Chinese original, 0.2 adds the language, localization, Git and public repository
> rules of 2026-12-12)

## 1. Game design pillars

1. **Every step is a decision**: fully turn-based. The world advances only when the player acts; there is no real-time
   pressure, but every choice has a cost.
2. **The world is made of small maps**: the open world consists of many independent small maps. Each small map is a
   complete exploration and combat space.
3. **Repeatable adventures, irreversible progress**: enemies, resources and exploration content of a small map can
   respawn; main quest progress, important items and base building are permanent.
4. **Survival is pressure, the base is the reward**: survival stats create pressure; building the base gives safety and
   long-term goals.
5. **The story has a trunk and branches**: one main quest line and several side quests, which can change the state of
   the world.

## 2. Technical principles

1. **Engine and language**: Godot 4.7.x, GDScript. C# only when performance truly needs it, justified in a spec first.
2. **Logic separated from presentation**: game rules (turns, combat formulas, survival stats, respawn rules) live in
   pure GDScript classes in `scripts/core/`, independent of nodes and scenes, and must be unit-testable in headless
   mode. Node scripts (`scripts/nodes/`) only handle presentation and input.
3. **Data-driven**: items, skills, monsters, recipes, quests and map settings live in `data/` (Resource or JSON); code
   hard-codes no game values.
4. **Communication through signals**: systems talk through signals or an event bus, not by fetching each other's nodes.
5. **Reproducible randomness**: every procedural generation and probability roll uses a random number generator with a
   settable seed, for debugging and replays.
6. **Layered saves**:
   - Permanent data (main quest flags, important items, the base)
   - Map state (can respawn; rebuilt on respawn)
   - Runtime state (not saved)
7. **Minimal plugins**: core systems (turns, combat, map switching, respawn, building) are our own; plugins only for
   peripheral systems (AI behavior trees, inventory UI, dialogue, camera, testing). Before adding a plugin, confirm it
   supports the current Godot version and record it in `docs/TOOLS.md`.

## 3. Language and localization

1. **Every file is English**: code, comments, test names, documents, specs, commit messages, PR descriptions, script
   output, and node, signal, resource and file names. Only the conversation with the owner is Traditional Chinese.
2. **CJK only in translations**: Traditional Chinese text is accepted only in the translation files under
   `translations/` (key-based CSV, the glossary, `translations/drafts/`). Adding another exception is a constitution
   amendment.
3. **Keys, not text, in code and scenes**: player-facing text is referenced by key (`tr("QUEST_001_TITLE")`); dialogue
   files hold structure and keys only.
4. **Chinese is the authored language**: the owner writes dialogue and quest text in Chinese; English is translated from
   it, and each English row records the hash of the Chinese text it was translated from. A check reports out-of-date
   and missing translations. The fallback locale during development is `zh_TW`.
5. **Fonts are freely licensed** (for example SIL OFL); each font and its licence are recorded.

## 4. Quality principles

1. **Every spec has acceptance criteria**, turned into GdUnit4 tests where possible.
2. **Tests first for core logic**: every public function in `scripts/core/` has tests.
3. **Checks**: GdUnit4 tests, gdlint, gdformat and the language check run before each commit and in GitHub Actions on
   push and pull request.
4. **Never weaken checks to pass**: no deleting or skipping failing tests, loosening assertions, disabling lint rules or
   widening the language check exceptions without the owner's approval.
5. **Feel and balance are not fixed in specs**: specs define mechanics and tunable parameters; actual values are tuned
   by playtesting and stored in `data/`.

## 5. Development workflow principles

1. **One spec per system**, small enough to finish within one stage.
2. **Every stage ends with a runnable demo scene** (`scenes/demo/`), playtested before the next spec.
3. **Prototypes use placeholder art** (color blocks, simple shapes); art replaces it once the system is stable.
4. **AI-generated content** (art, audio, translated text) is recorded in `assets/AI_CONTENT.md` (tool, date, amount of
   editing), following Steam's disclosure rules even though no Steam release is planned.
5. **Git**: `develop` is the default branch for daily work, `main` holds stable versions only. Each spec gets a branch
   `NNN-slug` (ASCII, lowercase kebab-case, `NNN` shared with `specs/NNN-slug/`), created from `develop` by
   `/speckit-specify`, and is merged into `develop` through a pull request. Releases are pull requests from `develop`
   into `main`. Both branches are protected on GitHub.
6. **Public repository**: the repository is public. Commits use the owner's GitHub noreply address; no personal
   address, key, token or password is ever committed (checked by a publish audit before the first push). Only assets
   whose licence allows public redistribution are committed.
7. **Licences**: code is MIT (`LICENSE`); art, audio and written content are CC BY-NC-ND 4.0 (`LICENSE-ASSETS.md`,
   which defines the scope). Third-party material keeps its own licence and is recorded with its source.

## 6. Art specification (to be decided, see TODO.md)

- Base tile size: TBD (candidates 32×32 or 48×48)
- View: TBD (top-down or 3/4 top-down)
- Palette: TBD (a limited palette recommended, for example 32 colors)
- Outline rules: TBD
