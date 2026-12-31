# TODO

> Icons: 👤 needs the owner (installing, buying, accounts, decisions)  🤖 can be done by the AI agent
> Status: `[ ]` not started  `[~]` in progress  `[x]` done

---

## Stage 0: Project documents (done)

- [x] 🤖 README.md, .gitignore, .gitattributes
- [x] 🤖 docs/TOOLS.md (tool list)
- [x] 🤖 docs/constitution-draft.md (draft project principles)
- [x] 🤖 TODO.md (this file)

## Stage 0.5: English-only rule and development conventions (before the project starts)

> Decided 2026-12-12, following fin_chart: **every file is English**; only the conversation with the owner is
> Traditional Chinese. Details in [docs/DEV-CONFIG-PORT.md](docs/DEV-CONFIG-PORT.md).

- [x] 🤖 Copy the general memories from fin_chart (batch 1, five memories)
- [x] 🤖 Rewrite CLAUDE.md in English; add the Response Language, Git Branches and Session Log sections (adapted from fin_chart)
- [x] 🤖 Rewrite README.md, TODO.md, docs/TOOLS.md, docs/ENV-CHECK.md in English
- [x] 🤖 Rewrite docs/constitution-draft.md in English: language and localization principles; Git rule `develop` / `main` + `NNN-slug` branches; skill name `/speckit-constitution`
- [x] 🤖 Translate the comments of .gitattributes and .gitignore
- [x] 👤 Player-facing text: Chinese only in Godot translation files (`translations/`); the owner writes dialogue and quest text in Chinese, Claude translates to English when needed (2026-12-12)
- [x] 👤 Translation workflow details (2026-12-12, DEV-CONFIG-PORT.md "Player-facing text and translation")
- [x] 👤 Dialogue workflow: the owner writes Chinese scripts, Claude splits them into dialogue files (structure + keys) and CSV rows; fallback locale `zh_TW` during development (2026-12-12)
- [x] 👤 Windows hook alternatives (2026-12-12, DEV-CONFIG-PORT.md "Windows alternatives")

## Stage 1: Development environment

> Checked on 2026-12-12 in WSL and then on native Windows; the Windows install list is in
> [docs/ENV-CHECK.md](docs/ENV-CHECK.md).

- [x] 👤 Install Godot 4.7.x (standard build): 4.7.2, `godot` command through a shim, `GODOT_BIN` set
- [x] 👤 Install VS Code extensions: godot-tools, GitHub Pull Requests, GitLens (Copilot Chat built in; Markdown All in One already installed)
- [x] 👤 Godot editor setting: Text Editor → External, pointing to VS Code (arguments `{project} --goto {file}:{line}:{col}`; global editor setting, verified 2026-12-12)
- [x] 👤 Install Git and Git LFS
- [x] 👤 Git LFS and `core.autocrlf false` (repository-local config); LFS rules in .gitattributes enabled
- [x] 👤 Check the GitHub email settings (confirmed on 2026-12-12): "Keep my email addresses private" and "Block command line pushes that expose my email" on
- [x] 👤 Choose the licences (2026-12-12): code MIT (`LICENSE`), assets CC BY-NC-ND 4.0 (`LICENSE-ASSETS.md`)
- [x] 👤 Create the **public** GitHub repository `Fredsstationen` (created with `gh repo create`, empty, `origin` set)
- [x] 👤/🤖 `git init` with `develop` as the default branch; repository-local `user.email` set to the GitHub noreply address (same value as fin_chart's local config)
- [x] 🤖 Publish audit `tools/publish_audit.py` (port of fin_chart's `publish_audit.sh`): keys, tokens, passwords, sensitive files, personal e-mail addresses in content, non-noreply author addresses; run by the pre-commit and pre-push hooks
- [ ] 👤/🤖 First commit, push to GitHub
- [x] 🤖 Branch protection of `develop` and `main` (`tools/github_protection.py`, port of fin_chart's `github_protection.sh`): pull requests only, required checks (none until CI), no force pushes, admins included; `main` created from `develop`
- [x] 👤 Replace Node.js v27 alpha with the LTS (26.15.0, MSI)
- [x] 👤 Install uv and gh; specify-cli 1.5.0 and gdtoolkit 4.5.0 installed with uv
- [x] 👤 `gh auth login` (browser sign-in); the repository's noreply address matches the signed-in account
- [x] 👤/🤖 Settle the Python version: 3.15 pinned in `.python-version`, hooks and scripts call `py -3.15`
- [ ] 👤 (Optional) turn off the `python.exe` / `python3.exe` App Execution Aliases in Windows settings
- [x] 🤖 Port fin_chart dev setup batch 2 (done 2026-12-12; see DEV-CONFIG-PORT.md "Batch 2" for the deviations): the four reply-language hooks; `reply_language` and `transcript` rewritten in Python (standard library only, with tests); session start / end hooks (Git Bash called by full path); memory `reply-language-self-check` (tools in `tools/`, hooks in `.claude/hooks/`)
- [x] 🤖 `tools/setup_git.ps1`: `core.hooksPath` = `tools/githooks`, `core.autocrlf false`, `pull.ff only`, LFS filters, noreply check (replaces fin_chart's install_dev_config.sh)

## Stage 2: AI agent and MCP

- [x] 👤 Choose the AI agent: Claude Code (VS Code extension)
- [x] 👤/🤖 Connect Godot MCP: Coding-Solo/godot-mcp built from a pinned commit (`tools/setup_godot_mcp.ps1`,
      `.mcp.json`; the npm release lacks a security fix)
- [x] 👤 GitHub MCP server: not used; GitHub work goes through `gh` (the failure was an unset
      `GITHUB_PERSONAL_ACCESS_TOKEN`); the owner removed the plugin in the claude.ai plugin settings
- [x] 🤖 Test over stdio: `run_project` on a throwaway project, `get_debug_output` shows `print` and `push_error`
- [x] 🤖 Test from Claude Code after a restart: the `godot` server is connected and its tools are callable; the
      GitHub plugin no longer loads

## Stage 3: Spec Kit

- [x] 👤 Install `specify-cli` 1.5.0 (done in stage 1)
- [x] 🤖 `specify init --here --integration claude --script py --extension git` (Claude Code, Python scripts, git
      extension with the auto-commit hooks disabled)
- [x] 🤖 Port fin_chart's override templates to Godot (`.specify/templates/overrides/`: plan with Design Delta, tasks,
      legacy-design, format-comparison); the 1.5.0 built-ins equal fin_chart's 1.4.3 ones, so no upstream merge
- [x] 👤 Dual Design Documents adopted permanently (2026-12-13)
- [x] 🤖 Generate the official constitution 1.0.0 from docs/constitution-draft.md with `/speckit-constitution`
- [x] 👤 Review and confirm the constitution (1.0.0, 2026-12-13)

## Stage 4: Godot project skeleton (done)

- [x] 🤖 Create the Godot project (project.godot) and the directory layout of the README (2026-12-13)
- [x] 🤖 i18n setup: `translations/` (key-based CSV with `_source_hash`, glossary, `drafts/`), fallback locale `zh_TW` (2026-12-13); the pixel font is an open decision
- [x] 🤖 Install GdUnit4 and write a first example test (2026-12-13, v6.2.3 in `addons/gdUnit4/`, `tests/smoke/translation_test.gd`)
- [x] 🤖 Checks as in the constitution section "Checks" (ported from fin_chart's `check.sh` / `check_items.sh`):
      one item list under `tools/`, a check command with `--only <item>` / `--list`, logs in
      `.dev/logs/<item>-latest.log`, results recorded per tree (2026-12-13, `tools/check.py`, `tools/check_items.py`)
- [x] 🤖 Pre-commit hook runs the check with change kinds (documents = `.md`, code = the rest) and carries the
      parent tree's recorded successes for unaffected items, only for identical content (2026-12-13)
- [x] 🤖 Pinned versions (Godot, GdUnit4, gdtoolkit) with a local version item (`tools/versions.json`, 2026-12-13)
- [x] 🤖 Assertion report (changed / removed assertions and added skips since `develop`; report only) (2026-12-13)
- [x] 🤖 GitHub Actions: one job `ci/<item>` per item running `--only <item>` (actions pinned by SHA, read-only
      permissions, logs as artifacts) and `ci/session-log` for pull requests into `develop`; required checks in
      `tools/github_protection.py` derived from the item list (2026-12-13, applied to `develop` and `main`)
- [x] 🤖 Post-edit hook for `.gd` files: `gdformat` + `gdlint`, blocking on errors (replaces fin_chart's Dart analyzer hook) (2026-12-13, `tools/gdscript_hook.py`)
- [x] 🤖 Git hooks: pre-commit runs gdlint, gdformat `--check`, GdUnit4 headless tests (2026-12-13, check items)
- [x] 🤖 Language check for repository files (CJK in every text file; `translations/` is the only exception), part of the checks and CI (2026-12-13, `tools/check_language.py`)
  - Also checks the translation files: Chinese changed but English not updated (hash comparison), missing English, keys used in code but missing in the CSV
- [x] 🤖 Install Godot State Charts (2026-12-13, v0.22.5 in `addons/godot_state_charts/`, smoke test `tests/smoke/state_charts_test.gd`)
- [x] 👤 Confirm the project can be run and debugged from VS Code (2026-12-13, confirmed by the owner)

## Stage 5: Specs (each spec = specify → plan → tasks → implement → demo)

- [x] 🤖 **Spec 001 Grid map and turn-based movement**: one small map, player grid movement, turn advance, simple enemies acting in turn (placeholder art) → demo (`specs/001-grid-turn-movement/`, demo `scenes/demo/grid_demo.tscn`, 2026-12-13)
- [x] 🤖 **Spec 002 Joined maps and switching**: a world of several small maps, moving across map edges, enemies pursuing across edges and walking home, the whole world simulated every turn → demo (`specs/002-linked-maps/`, demo `scenes/demo/world_demo.tscn`, 2026-12-13). Map tools only evaluated (LDtk, Tiled + YATI, TileMapLayer: `specs/002-linked-maps/research.md` R8); adopting one is a later spec that starts with a spike on 4.7.2
- [x] 🤖 **Spec 003 Turn-based combat**: melee, ranged, hit and damage formulas (values in data/) → demo (`specs/003-turn-based-combat/`, demo `scenes/demo/world_demo.tscn`, 2026-12-14). One shared selection (click / Tab / auto-targeting with T; F melee, E ranged), stable enemy ids, an unreachable attack uses the turn. The Spec 002 enemy density note is resolved: the demo maps have two enemy kinds and fewer enemies (`research.md` R11), balance accepted in the owner's playtest
- [x] 🤖 **Spec 004 Codex collaboration**: Codex as a second agent (shared rule book `AGENTS.md`, review call, writer trailers); see `specs/004-codex-collaboration/` → no demo (2026-12-14; branch protection applied by the owner on 2026-12-15)
- [x] 🤖 **Spec 005 Field of view**: player field of view (visible cells, fog of war, remembered terrain) and NPC perception (sight ranges, line of sight through walls), one symmetric visibility rule in `scripts/core/` → demo (`specs/005-field-of-view/`, demo `scenes/demo/world_demo.tscn`, 2026-12-15). Enemies remember the player's last known cell; only enemies that saw the player pursue across edges. The owner's playtest lowered the demo's enemy sight range from 6 to 4
- [x] **Spec 006 Enemy AI**: implemented shortest paths, wandering, pursuit, provocation and flight in pure GDScript. LimboAI evaluated and deferred (research.md R1). All seven owner playtests passed. Owner-approved final self-review recorded in [Spec 006 evidence](specs/006-enemy-ai/evidence.md#t053-final-review).
- [ ] 🤖 **Spec 007 Data layer**: item, skill and monster data formats → demo (`specs/007-data-layer/`, demo `scenes/demo/world_demo.tscn`). One catalog folder of JSON files read by our own parser (Pandora and native Resources evaluated: `research.md` R1); skills with cost, cooldown, heal and area; stamina; number keys 1 to 9; catalog screen on C; D1 to D34 data messages. To confirm at the first export: the exported game contains the `.json` files of `data/catalog/` (R2)
- [ ] 🤖 **Red-first test gate** (right after Spec 007, number assigned when it starts; owner decision 2026-12-21): new tests must be seen failing before implementation. (1) the rule in `AGENTS.md` "Development Workflow"; (2) `tools/red_gate.py` records a red run (at least one failure, suite and test names, test file hashes, expected-green tests with a reason) and a Claude Code `PreToolUse` hook on `Write|Edit` refuses changes to non-test `scripts/core/` files without a matching record; (3) a `red-evidence` check item: every test function added or changed on the branch since `develop` appears in a record (covers Codex, whose hooks do not run) → no demo
- [x] 🤖 **Spec 008 Inventory and equipment**: native GDScript pack, ground supplies, weight, armor, weapons and Pipe Sweep. Owner retained all [attack and sight ranges](specs/008-inventory-equipment/ranges.md) after playtesting. Local review complete, pending publication.
- [ ] 🤖 **Spec 009 Roguelike respawn and permanent flags**: map respawn rules, permanent important items / events, seeded RNG → demo
- [ ] 🤖 **Spec 010 Procedural maps**: own rooms-and-corridors algorithm, later Gaea 1.x or WFC if needed → demo
- [ ] 🤖 **Spec 011 Survival system**: hunger, thirst, fatigue, injuries / bleeding → demo
- [ ] 🤖 **Spec 012 Base building**: placement, recipes, material use, base functions → demo
- [ ] 🤖 **Spec 013 Main and side quests**: quest system, dialogue (Dialogic or Dialogue Manager, chosen by key-based translation support) → demo
- [ ] 🤖 **Spec 014 Save and load**: three-layer saves (permanent / map / runtime) → demo
- [ ] 🤖 **Spec 015 UI / HUD**: status bar, inventory screen, map screen (layouts checked with English text) → demo
- [ ] 🤖 **Gemini as a third reviewer** (number assigned when it starts; owner decision 2026-12-20): evaluate and add Gemini to the review workflow (roles and review points in `AGENTS.md`, `tools/review_call.py` with its tests, read-only and cost safeguards, relation to the owner's Agent-Hub) → no demo

## Stage 6: Art pipeline (can run alongside stage 5)

- [ ] 👤 Decide the art spec: tile size (32×32 / 48×48), view, palette size, outline rules
- [ ] 🤖 Write docs/ART_SPEC.md (sizes, palette, character / tile / item lists)
- [ ] 👤 Buy or install Aseprite (or start with Pixelorama)
- [ ] 👤 (Optional) Buy Retro Diffusion Lite, or sign up for PixelLab
- [ ] 👤/🤖 Connect Aseprite MCP (diivi/aseprite-mcp)
- [ ] 🤖 Create assets/AI_CONTENT.md (record of AI content: art, audio, translated text)
- [ ] 🤖 First assets: player, 3 enemies, 1 dungeon tileset, 10 item icons → replace placeholders

## Open decisions

- [ ] 👤 Final game title and world overview
- [ ] 👤 Main quest outline
- [x] 👤 Whether to pay for the AI agent: paid subscription (2026-12-12)
- [x] 👤 Repository visibility: public, following fin_chart's rules, author address hidden (2026-12-12)
- [ ] 👤 Target platforms (PC first? Steam Deck?)
- [ ] 👤 CJK pixel font: Fusion Pixel 12px (`zh_tw`, OFL) was chosen, but its bundled upstream licences break two
      repository rules (Chinese text in Cubic 11's licence, the author's address in Galmuri's); postponed to the art
      style decision of stage 6 (2026-12-13). Options: a narrow exception for third-party licence files, or a
      download script with a pinned hash
