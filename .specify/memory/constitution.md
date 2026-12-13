# Fredsstationen Constitution

## Core Principles

### I. Design First

Every change, bug fixes included, starts with `/speckit-specify`, run from an up-to-date `develop` (the git
extension creates the `NNN-slug` branch from the current `HEAD`), which creates `specs/NNN-slug/spec.md`. A bug-fix
spec MAY be short but MUST contain reproduction steps and acceptance criteria.

- Every spec states which Game Design Pillar(s) it serves.
- `plan.md` MUST contain a **Design Delta** against `specs/architecture.md` (created by the first spec) and every
  related `specs/NNN-*/` document: what changes in components, scenes, flows, classes, data files and saved data,
  which files and classes are added, changed or removed, and whether the plan conflicts with the current design.
- Implementation starts only after the design has been summarized to the owner and confirmed.
- When the implementation has to diverge from the design, update the design documents first and record the reason
  in them.

Rationale: decisions are cheapest to change on paper, and the Design Delta keeps `specs/architecture.md` the
accurate picture of `develop`.

### II. Testability First

Code that can be tested takes priority over code that merely runs.

- Decide how each change is verified before writing it; write or update the tests first, run them and see them fail.
- Game rules (turns, combat formulas, survival stats, respawn rules, building, quest state) live in pure GDScript
  classes under `scripts/core/`, independent of nodes and scenes, and are unit-tested headless with GdUnit4. Every
  public function in `scripts/core/` has tests.
- Every functional requirement, acceptance scenario and success criterion MUST be verified by an automated test that
  runs without a person, turned into GdUnit4 tests wherever possible.
- Node scripts (`scripts/nodes/`) only handle presentation and input and stay thin. What headless unit tests cannot
  reach (scene wiring, input mapping, signals between nodes) is covered by headless scene tests where possible;
  `plan.md` lists what cannot be automated and why.
- Development tooling in `tools/` is covered by `unittest` tests with fake tools, plus automated verification against
  the real service where one exists.
- Playtests and manual checks (for example a `quickstart.md` walk-through or a demo scene) MAY supplement the
  automated tests but MUST NOT be the only verification of a rule.

Rationale: a turn-based game is a set of rules; rules kept apart from nodes can be proven by fast headless tests, and
a check that needs a person is skipped sooner or later.

### III. Never Weaken Checks

Do not delete or skip failing tests, loosen assertions, disable lint rules (gdlint or gdformat settings, ignore
comments), widen the language check exceptions, or bypass git hooks (`--no-verify`, `-n`) to make checks pass. Any
exception requires the owner's explicit approval before it is made. The assertion report (section "Checks") makes
changed or removed assertions and added skips visible in review.

Rationale: a check that is weakened to pass no longer protects anything.

### IV. Minimal Plugins

The game uses Godot 4.7.x and GDScript. C# is used only when performance truly needs it, justified in a spec first.

- Core systems (turns, combat, map switching, respawn, building) are written in this project.
- Plugins are used only for peripheral systems (AI behavior trees, inventory UI, dialogue, camera, testing).
- Before adding a plugin, confirm it supports the current Godot version and that its licence allows public
  redistribution; record it with its reason in `docs/TOOLS.md` and in the feature's `research.md`.

Rationale: every plugin is code to audit, upgrade and keep working with each Godot release; owning the core systems
keeps the game's rules under our tests.

### V. Data-Driven, Reproducible Game Logic

- **Data-driven**: items, skills, monsters, recipes, quests and map settings live in `data/` (Resource or JSON); code
  hard-codes no game values.
- **Signals**: systems communicate through signals or an event bus, not by fetching each other's nodes.
- **Reproducible randomness**: every procedural generation and probability roll uses a random number generator with a
  settable seed, for debugging, tests and replays.
- **Layered saves**: permanent data (main quest flags, important items, the base), map state (can respawn; rebuilt on
  respawn) and runtime state (not saved) are kept apart.

Rationale: data in files can be tuned by playtesting without code changes, seeded randomness makes failures
reproducible in tests, and layered saves are what make "repeatable adventures, irreversible progress" possible.

### VI. English Files, Keyed Text

- Every file in the repository is English: code, comments, test names, documents, specs, commit messages, pull
  request descriptions, script output, and node, signal, resource and file names. Only the conversation with the
  owner is Traditional Chinese.
- Traditional Chinese text is accepted only in the translation files under `translations/` (key-based CSV, the
  glossary, `translations/drafts/`). Adding another exception is an amendment to this constitution. CJK samples in
  tests are written as `\u` escapes.
- Player-facing text is referenced by key (`tr("QUEST_001_TITLE")`); dialogue files hold structure and keys only.
- Chinese is the authored language: the owner writes dialogue and quest text in Chinese; English is translated from
  it, and each English row records the hash of the Chinese text it was translated from. A check reports out-of-date
  and missing translations. The fallback locale during development is `zh_TW`.
- Fonts are freely licensed (for example SIL OFL); each font and its licence are recorded.

Rationale: one language in the repository keeps every tool, review and search simple, and keyed text lets the
Chinese original and its translations evolve without touching code or scenes.

## Game Design Pillars

Every spec states which pillar(s) it serves; a feature that serves none needs the owner's explicit approval.

1. **Every step is a decision**: fully turn-based. The world advances only when the player acts; there is no
   real-time pressure, but every choice has a cost.
2. **The world is made of small maps**: the open world consists of many independent small maps. Each small map is a
   complete exploration and combat space.
3. **Repeatable adventures, irreversible progress**: enemies, resources and exploration content of a small map can
   respawn; main quest progress, important items and base building are permanent.
4. **Survival is pressure, the base is the reward**: survival stats create pressure; building the base gives safety
   and long-term goals.
5. **The story has a trunk and branches**: one main quest line and several side quests, which can change the state
   of the world.

## Development Workflow

- **One spec per system**, small enough to finish within one stage.
- **Every stage ends with a runnable demo scene** (`scenes/demo/`), playtested before the next spec.
- **Prototypes use placeholder art** (color blocks, simple shapes); art replaces it once the system is stable.
- **Feel and balance are not fixed in specs**: specs define mechanics and tunable parameters; actual values are tuned
  by playtesting and stored in `data/`.
- **Checks** (section "Checks") run at the end of every task phase. On failure, read the logs, explain the root
  cause, then fix.
- Stop and report to the owner after three failed rounds on the same problem.
- **AI-generated content** (art, audio, translated text) is recorded in `assets/AI_CONTENT.md` (tool, date, amount of
  editing), following Steam's disclosure rules even though no Steam release is planned.
- **Git**: `develop` is the default branch for daily work, `main` holds stable versions only; both are protected on
  GitHub and accept changes only through pull requests whose required checks are green, merged on GitHub. Each spec
  gets a branch `NNN-slug` (ASCII, lowercase kebab-case, `NNN` shared with `specs/NNN-slug/`). Releases are pull
  requests from `develop` into `main`.
- Before merging a branch into `develop`: update `specs/architecture.md` when the feature changes what it describes,
  and commit a `docs/SESSION_LOG.md` note (Done / Status / Next) on the branch.
- Commits and merges are made only when the owner asks.

## Checks

- **One item list**: every check (GdUnit4 tests, gdlint, gdformat `--check`, the language check, the tool tests,
  the version pins and the others listed in `CLAUDE.md`) is an item of one list under `tools/`. The local check,
  the GitHub workflow and the required checks of branch protection all read that list; a new check is added there
  once.
- **Same command everywhere**: an item runs the same command locally and on GitHub. Each GitHub job `ci/<item>`
  runs exactly the local check restricted to that item (`--only <item>`); there is no second definition of a check.
- **Every commit is checked**: the pre-commit hook runs every item that applies to what the commit changes
  (documents are `.md` files, code is every other file). An item whose kinds the commit leaves unchanged carries
  the parent tree's recorded success, and only when the checked content is identical to the committed tree;
  otherwise it runs. The hook cancels the commit when an item that runs fails. Manual runs of the check and the
  GitHub checks run every item.
- **Pull requests**: `develop` and `main` accept a pull request only when every required check, as derived from the
  item list, is green.
- **Pinned tool versions**: Godot, GdUnit4 and gdtoolkit are pinned in the repository. The GitHub workflow installs
  the pinned versions, and a local item compares the installed versions with the pins, so an upgrade on one side
  only is noticed.
- **Assertion report**: the check prints, for review only, the assertions and test cases changed or removed on the
  branch since it forked from `develop` and the skips added; it is never part of the result (Principle III).
- **Handoff note**: the GitHub check `ci/session-log` requires every pull request into `develop` to change
  `docs/SESSION_LOG.md`.

Rationale: one list and one command keep the local and GitHub results comparable; checking every commit, with
carried successes only for identical content, keeps `develop` green without rerunning what cannot have changed;
pinned versions make a green local run mean a green GitHub run.

## Dual Design Documents

Every feature directory, bug fixes included, contains two design documents next to the Spec Kit artifacts:

- `legacy-design.md`, from `.specify/templates/overrides/legacy-design-template.md`, written from the spec without
  copying `plan.md` (background, at least two options, component / flow / class Mermaid diagrams);
- `format-comparison.md`, from `format-comparison-template.md`, recording how the two formats differ and, after
  implementation, which one predicted the actual changes better.

Spec Kit artifacts are authoritative for implementation. A bug-fix spec MAY keep both documents short. Dropping or
changing this requirement is an amendment to this constitution.

Rationale: the two formats catch different gaps; a second, independently written design and a recorded comparison
make omissions visible. Adopted permanently by the owner on 2026-12-13, carried over from fin_chart's practice.

## Public Repository and Licences

- The repository is public. Commits use the owner's GitHub noreply address; no personal address, key, token or
  password is ever committed (checked by the publish audit in the git hooks). Only assets whose licence allows public
  redistribution are committed.
- Code is MIT (`LICENSE`); art, audio and written content are CC BY-NC-ND 4.0 (`LICENSE-ASSETS.md`, which defines the
  scope). Third-party material keeps its own licence and is recorded with its source.

## Art Specification

To be decided (see `TODO.md`); each value is fixed by a spec and then recorded here as an amendment.

- Base tile size: TBD (candidates 32×32 or 48×48)
- View: TBD (top-down or 3/4 top-down)
- Palette: TBD (a limited palette recommended, for example 32 colors)
- Outline rules: TBD

## Governance

- This constitution overrides other guidance. `CLAUDE.md` holds the operational details (commands, hooks, paths)
  and references these principles instead of repeating them.
- Amendments are made with `/speckit-constitution`, require the owner's approval, and update the Sync Impact Report
  and the version: MAJOR for removing or redefining a principle, MINOR for adding a principle or section or
  materially expanding guidance, PATCH for wording.
- `/speckit-plan` checks the gates of every principle; `/speckit-analyze` reports violations.

**Version**: 1.0.0 | **Ratified**: 2026-12-13 | **Last Amended**: 2026-12-13
