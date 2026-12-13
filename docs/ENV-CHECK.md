# Development Environment Check and AI Skill Selection

> First check: 2026-12-12 in WSL2 (Ubuntu 26.04), project at `E:\SW\Code\godot\Fredsstationen` (`/mnt/e/...` in WSL).
> Development then moved to **native Windows**; the Windows check of the same day is in section 2.

---

## 1. WSL check (2026-12-12, for reference only)

| Item | Status | Notes |
|---|---|---|
| Godot 4.7.x | ❌ not installed | Not found in WSL or Windows |
| Git | ✅ 2.53.0 (WSL) | user.name / email set |
| Git LFS | ❌ | No git-lfs in WSL |
| GitHub CLI (gh) | ✅ 2.106.0 (WSL) | Signed in |
| Node.js | ⚠️ | No node in WSL |
| uv | ✅ 0.13.9 (WSL) | |
| Spec Kit (specify) | ✅ 1.4.3 (WSL) | 1.5.0 available |
| Python | ✅ 3.14.4 (WSL) | |
| gdtoolkit (gdlint / gdformat) | ❌ not installed | |
| Claude Code | ✅ 2.1.332 (WSL) | |
| Godot MCP | ❌ not set up | |
| GitHub MCP | ⚠️ connection fails | HTTP 400 (badly formatted Authorization header), needs re-authentication |
| Aseprite | ❌ not installed | Needed in stage 6 only |

Tools installed in WSL (uv, gh, specify, Claude Code, git settings) do **not** carry over to Windows.

## 2. Windows check (2026-12-12)

| Item | Status | Notes |
|---|---|---|
| Godot 4.7.x | ❌ not installed | |
| Git for Windows | ✅ 2.56.1 | user.name set; `core.autocrlf` not set |
| Git LFS | ✅ 3.8.1 | `git lfs install` not run yet |
| GitHub CLI (gh) | ❌ not installed | |
| Node.js | ⚠️ v27.0.0-alpha | Development build; replace with LTS (MCP servers; `npx skills` needs 22.20+) |
| uv | ❌ not installed | |
| Spec Kit (specify) | ❌ not installed | |
| gdtoolkit | ❌ not installed | |
| Python | ✅ 3.15.2 (`C:\Python315`, through `py -3`) | `python3` is the Microsoft Store alias and fails (exit 49) |
| `bash` on `PATH` | ⚠️ | `C:\WINDOWS\system32\bash.exe` is the **WSL** launcher; Git Bash is `C:\Program Files\Git\bin\bash.exe` |
| `timeout` on `PATH` | ⚠️ | Windows `timeout.exe` (a pause command), not coreutils |
| Claude Code | ✅ VS Code extension 2.1.345 | The `claude` command is not on `PATH` (the extension's binary is under `resources\native-binary\`) |
| gamedev skills | ✅ | router, godot, disciplines, genres, workflows (user scope) |
| VS Code extensions | ⚠️ | git-graph and Markdown All in One present; godot-tools, GitLens, GitHub Pull Requests, Copilot missing |
| Godot MCP | ❌ not set up | |
| GitHub MCP | ⚠️ connection fails | Same HTTP 400 as in WSL |
| Package managers | ✅ winget, Chocolatey | |
| Disk | ⚠️ | E: about 134 GB free |

### To do on Windows

- [x] Godot 4.7.2 standard build (winget `GodotEngine.GodotEngine --version 4.7.2`; winget's latest is 4.8, but the
      project and the gamedev skills target 4.7.x). Without admin rights winget creates no `godot` alias, so:
      `%USERPROFILE%\.local\bin\godot.cmd` starts the console executable, and the user variable `GODOT_BIN` points to it
- [x] Git LFS and line endings, in the repository's local config only (`git lfs install --local`,
      `core.autocrlf false`, `pull.ff only`); LFS rules in `.gitattributes` enabled
- [x] Node.js LTS 26.15.0 (winget `OpenJS.NodeJS.LTS`, MSI; npm 11.21.3) after the owner removed the v27 alpha. fnm
      1.39.0 is also installed, but MCP servers started by Claude Code need `npx` on `PATH` without shell setup
- [x] uv 0.13.14 → specify-cli 1.5.0 and gdtoolkit 4.5.0 (`uv tool install --python 3.15 ...`, in `%USERPROFILE%\.local\bin`)
- [x] gh 2.106.1
- [x] `gh auth login` (browser sign-in; owner)
- [x] Start Menu shortcut "Godot 4.7.2" (the winget package is a portable zip and adds none)
- [x] Python: `.python-version` pins 3.15; hooks and scripts call `py -3.15`
- [ ] (Optional, owner) turn off the `python.exe` / `python3.exe` App Execution Aliases
- [x] VS Code extensions: godot-tools 2.7.1, GitLens 19.7.0, GitHub Pull Requests 0.186.0; Copilot Chat is built into
      VS Code 1.150
- [x] Godot MCP: Coding-Solo/godot-mcp built from a pinned commit by `tools/setup_godot_mcp.ps1`, started by
      `.mcp.json` (stage 2, 2026-12-13; details in `docs/TOOLS.md` section 4)
- [x] GitHub MCP: not used (owner decision 2026-12-13); the cause of the HTTP 400 was the unset
      `GITHUB_PERSONAL_ACCESS_TOKEN`; GitHub work goes through `gh`
- [x] Claude Code (VS Code extension) and gamedev skills
- [x] `git init` (branch `develop`), repository-local noreply `user.email` (same value as fin_chart's)

### Other notes

- `.gitignore` ignores `export_presets.cfg`; to export the game automatically in CI it has to be versioned.
- The project folder is a git repository since 2026-12-12 (no commit yet) and has no `project.godot` (created in stage 4 batch 1, 2026-12-13).
- Tools installed by uv run on Python 3.15.2; new terminals pick up the updated `PATH` (restart VS Code once).

---

## 3. AI agent skills: awesome-gamedev-agent-skills

Source: <https://github.com/gamedev-skills/awesome-gamedev-agent-skills> (Apache-2.0; the skills target Godot 4.7.2,
matching this project).

Installing the full `gamedev` bundle (79 skills + router) truncates the skill list descriptions and makes the right
skill harder to pick, so **only the needed sub-packages** are installed. Installed on Windows on 2026-12-12:

```bash
claude plugin marketplace add gamedev-skills/awesome-gamedev-agent-skills
claude plugin install router@awesome-gamedev-agent-skills
claude plugin install godot@awesome-gamedev-agent-skills
claude plugin install disciplines@awesome-gamedev-agent-skills
claude plugin install genres@awesome-gamedev-agent-skills
claude plugin install workflows@awesome-gamedev-agent-skills
```

(Sub-packages install as a whole. For a leaner setup, copy only the skill folders below into the project's
`.claude/skills/`, versioned with Git but without automatic updates.)

### Skills this project needs

| Group | Skill | Use / spec |
|---|---|---|
| Godot | `godot-gdscript` | All code |
| Godot | `godot-nodes-scenes` | Stage 4 skeleton, autoloads, small-map scenes |
| Godot | `godot-signals-groups` | Signals and the event bus (principle 2.4) |
| Godot | `godot-tilemap` | Specs 001 / 002 / 008 / 010 |
| Godot | `godot-resources` | Spec 005 data layer (`.tres` in `data/`) |
| Godot | `godot-ui-control` | Specs 006, 013 |
| Godot | `godot-animation` | Tweens for turn-based movement and attacks |
| Godot | `godot-gdscript-headless-testing` | Headless tests and CI (principles 2.2, 4.3) |
| Godot | `godot-export` | PC / Steam Deck export |
| Concept | `game-ai`, `ai-behavior-trees-utility-ai` | Spec 004 enemy AI, A* pathfinding |
| Concept | `procedural-gen` | Specs 007 / 008: seeded RNG, rooms and corridors, WFC, loot tables |
| Concept | `save-systems` | Spec 012 three-layer saves |
| Concept | `dialogue-systems` | Spec 011 dialogue |
| Concept | `game-ui-ux` | Spec 013 |
| Concept | `create-game-assets` | Stage 6 art spec and asset QA (matches `assets/AI_CONTENT.md`) |
| Concept | `camera-systems` | 2D camera follow |
| Concept | `level-design` | Key / ability gating between small maps, soft-lock checks |
| Concept | `performance-optimization` | Late performance tuning |
| Genre | `roguelike` | Turn order, field of view, seeded RNG, respawn / permanence |
| Genre | `rpg` | Specs 003 / 006 / 011: stats, damage formulas, equipment, quests |
| Genre | `survival-crafting` | Specs 009 / 010: survival stats, recipes, base building |
| Workflow | `game-docs` | GDD and code consistency checks (with Spec Kit) |
| Workflow | `prototype-fast` | Demo scene of each spec |
| Workflow | `steam-publish` | Release |
| — | `router` | Picks skills automatically |

Not needed: skills for other engines (Unity, Unreal, Web, Bevy, Roblox and so on), and `godot-3d-essentials`,
`godot-multiplayer`, `godot-csharp`, `platformer`, `fps-shooter`, `tower-defense`, `card-game`, `puzzle`,
`itch-publish`.
