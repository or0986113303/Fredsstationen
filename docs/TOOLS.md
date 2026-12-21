# Development Tools

> Principle: free first; pay for art tools and the AI agent when needed.
> Compiled 2026-12-12 (versions, prices and free quotas change; check the official sites before installing).

---

## 1. Core development environment (free)

| Item | Tool | Notes |
|---|---|---|
| Game engine | Godot 4.7.x (standard build, GDScript) | MIT open source, no royalties |
| Editor | VS Code | |
| Version control | Git + GitHub (**public** repository) | Git LFS recommended for source art (mind the free quota); only redistributable assets may be committed |
| Workflow | Spec Kit (`specify-cli`) | Spec-driven development |
| Scripting for dev tools | Python 3.15 (`py -3.15`) | Hook and check tools, standard library only (see [DEV-CONFIG-PORT.md](DEV-CONFIG-PORT.md)) |

### VS Code extensions

| Extension | Purpose | Need |
|---|---|---|
| godot-tools | GDScript language features, debugging, running the project from VS Code | Required |
| GitHub Copilot (Free) | Completion, chat, agent mode | Required (free plan) |
| GitHub Pull Requests | PR / issue management | Recommended |
| GitLens | Git history, comparisons | Recommended |
| Markdown All in One | Writing spec documents | Recommended |
| Error Lens, Todo Tree | More visible errors and to-dos | Optional |

---

## 2. Godot plugins (open source, free), by game system

| Game system | Plugin / built-in feature | Notes |
|---|---|---|
| Open world (joined small maps) | Our own `WorldEngine` (Spec 002); map editing: LDtk + LDtk Importer or Tiled + YATI (evaluated, not adopted) | Map switching is a core system of ours. Tool evaluation in `specs/002-linked-maps/research.md` R8: LDtk fits a world grid of small maps best (the Importer lists Godot 4.3, no 4.7 statement); YATI states a test with Godot 4.7.2 and Tiled 1.12.2. Adopting one is a later spec that starts with a spike on 4.7.2 |
| Fully turn-based | Built-in TileMapLayer + AStarGrid2D | Grid maps, pathfinding |
| Turn / state flow | Godot State Charts v0.22.5 (`addons/godot_state_charts/`, MIT, enabled) | Player turn, enemy turn, animating, in event |
| Enemy AI | LimboAI | Evaluated in Spec 006. The four modes run synchronously in pure GDScript without scene nodes or extension binaries. Reconsider for group tactics. |
| Dialogue / story | Dialogic or Dialogue Manager | Main and side quest dialogue branches; chosen in Spec 013 by key-based translation support |
| RPG data | Our own catalog (JSON in `data/catalog/`, `CatalogParser`, Spec 007); Pandora evaluated, not adopted | Items, skills, monsters and the player. Pandora 1.0-alpha10 supports 4.7 but calls itself alpha and does not check values; `.tres` rounds `1.5` into an `int` field without a message. Evaluation in `specs/007-data-layer/research.md` R1 |
| Roguelike map generation | Gaea 1.x (stable) | 2.0 is still in early development; not for the real project yet |
| | WFC solver (godot-constraint-solving) | Wave function collapse dungeon generation |
| Important items that never respawn | Built-in Resource / ConfigFile saves | Own "permanent flag" system; add godot-sqlite if needed |
| Survival building | GLoot (inventory) + built-in TileMapLayer (placement) | No mature open-source building framework; the building system is our own |
| Camera | Phantom Camera | Follow, switching, shake |
| Localization | Built-in TranslationServer (key-based CSV) | `translations/`, fallback locale `zh_TW` during development |
| Testing | GdUnit4 v6.2.3 (`addons/gdUnit4/`, MIT, pinned in `tools/versions.json`) + GdUnit4 GitHub Action | GdUnit4 v6 needs Godot 4.5+; run with `py -3.15 tools/run_gdunit.py` |
| Code quality | gdtoolkit (gdlint / gdformat) | |

---

## 3. AI agents

| Option | Cost | Notes |
|---|---|---|
| GitHub Copilot Free (VS Code agent mode) | Free | For getting started; 2,000 completions a month plus a few AI credits, limited |
| OpenCode / Cline + local model (Ollama) | Free | Needs own setup; quality depends on the local model |
| Google Antigravity | Free (weekly quota) | Free Gemini CLI sign-in ended on 2026-06-18; now provided through Antigravity |
| ⭐ Claude Code or Copilot Pro | Monthly fee | Recommended paid item. Claude Code has no free plan; long autonomous development (Spec Kit + MCP) differs a lot in results and quota |

In use since Spec 004 (2026-12-14): Claude Code and Codex (OpenAI, VS Code extension), both reading the shared rule
book `AGENTS.md`. One writes a spec, the other reviews it through `tools/review_call.py`, which runs the other
agent's bundled CLI synchronously and read-only (`codex exec -s read-only`; `claude -p` with Read, Grep and Glob
only). Codex project hooks need hook trust that the extension cannot give yet, so Codex follows the manual fallbacks
of `AGENTS.md`; see `specs/004-codex-collaboration/evidence.md`.

---

## 4. MCP servers

| MCP server | Purpose | Cost |
|---|---|---|
| Coding-Solo/godot-mcp | Launch the editor, run the project, read debug output, create scenes / nodes | Free, open source |
| godot-mcp-enhanced | 46 tools, an "edit → run → verify" loop, with safety guards | Free, open source |
| GitHub MCP Server (official) | Read and write issues / PRs / repositories; can map to Spec Kit tasks | Free |
| diivi/aseprite-mcp | Edit pixel art, animate and export sprite sheets in Aseprite | Free, open source (needs Aseprite) |
| PixelLab MCP | Generate characters, animations, tilesets | Paid (API credits) |

> The paid godot-mcp-pro (about $15, closed source) is not needed; the two free ones above are enough.

### In use (stage 2, 2026-12-13)

- **Godot MCP: Coding-Solo/godot-mcp, built from source.** The npm release 0.1.1 (2026-02-03) predates the fix for
  arbitrary script instantiation through `add_node` / `create_scene` (merged 2026-04-16), so
  `tools/setup_godot_mcp.ps1` clones the repository to `%USERPROFILE%\.local\share\godot-mcp`, checks out a pinned,
  reviewed commit, installs from the lockfile with `npm ci --ignore-scripts` and builds. The project's `.mcp.json`
  starts the build with `GODOT_PATH` = `GODOT_BIN` (the console executable; Node's `execFile` cannot run the
  `godot.cmd` shim). Review notes: stdio only, no network calls, Godot started through `execFile` with argument
  arrays; `npm audit` reports advisories in the MCP SDK's HTTP transports, `axios` (never imported) and `zod`, none
  reachable over stdio. Before moving the pin, read the diff of `src/index.ts` and `src/scripts/godot_operations.gd`.
- **GitHub MCP: not used.** The plugin synced from the claude.ai account sends `Bearer ${GITHUB_PERSONAL_ACCESS_TOKEN}`,
  which is not set, hence the "badly formatted Authorization header". Owner decision: GitHub work goes through the
  `gh` CLI (already signed in). `enabledPlugins` in the project settings does not override a plugin synced from the
  account; the owner removed it in the claude.ai plugin settings (do not press "complete setup", which asks for a
  token). The local copy under `~/.claude/plugins/synced/` disappears after one or two restarts.
- godot-mcp-enhanced was not chosen: one maintainer, and it runs dynamic GDScript by design.

---

## 5. Art and audio

| Category | Free | Recommended paid |
|---|---|---|
| Pixel drawing | Pixelorama, LibreSprite | ⭐ Aseprite (one-time about US$20, or build from source). Aseprite MCP and Retro Diffusion both need it |
| Map editing | LDtk (candidate, see section 2) | Tiled + YATI (candidate) |
| AI pixel art | MakePixel (image to pixel art, free) | Retro Diffusion Lite ($20 one-time, runs locally) or PixelLab (subscription / credits) |
| Sound effects (optional) | jsfxr / Bfxr, LMMS | — |
| Fonts | Freely licensed only (for example SIL OFL); CJK pixel candidates: Cubic 11, Fusion Pixel Font | — |

> Steam: AI-generated content that players can see or hear in the game (art, audio, text, AI translation included)
> must be disclosed; using AI to write code does not. No Steam release is planned, but development follows these rules.
> Never use screenshots or assets of the reference game as AI generation references, to avoid copyright risk.

---

## 6. Cost overview

| Tier | Content | Estimate |
|---|---|---|
| All free | Godot, VS Code, GitHub, every plugin, Godot / GitHub MCP, Copilot Free, Pixelorama, LDtk | $0 |
| Minimum recommended paid | + Aseprite + Retro Diffusion Lite (both one-time) | About US$40 (one-time) |
| Recommended AI paid | + Claude Code or Copilot Pro | Monthly, by plan |
| Advanced art (optional) | + PixelLab | By usage |
