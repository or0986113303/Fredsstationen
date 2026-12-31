# Known Issues

Defects found during development that are not fixed yet, and limitations that were accepted on purpose. Each entry
says when it happens, what it affects and whether the root cause is known. Add an entry when a defect is found and not
fixed in the same change; when it is fixed, move it to "Resolved" with the change that fixed it. Never delete an entry.

Last reviewed: 2026-12-21 (Spec 007, branch `007-data-layer`), by going through `docs/SESSION_LOG.md`, every
`specs/*/research.md`, `spec.md` and `evidence.md`, and the local review responses.

## Open defects

### KI-001: A map with any error also reports "the world has no player start"

- **Found**: 2026-12-21, while writing a Spec 007 test; the code dates from Spec 002.
- **Condition**: the map that holds `@` has any problem `MapLayoutParser` reports (an unknown character, a row of the
  wrong length, more than 40 x 22 cells, and so on). No catalog or combat data is needed.
- **Reproduction**: one map `["@.X", "...", "..."]` without combat gives
  `map 'field': row 0, column 2: unknown character 'X' (use # . @ E)` and `the world has no player start '@'`.
- **Impact**: a second, misleading message: the `@` is there. The demo shows the data error anyway, so play is not
  affected; only the reading of the error list is.
- **Root cause**: known. `WorldParser.parse` (`scripts/core/world_parser.gd`) skips a map with `continue` as soon as
  its layout has errors, before it looks for the player start, so the start is never found.
- **Status**: not fixed. A fix needs the map parser to report whether the rows contain `@` even when the layout is
  invalid, and a decision on the message order; it changes Spec 002 behavior, so it goes through Spec Kit.

### KI-002: An unusable `monsters.json` makes every monster on the maps an unknown character

- **Found**: 2026-12-21, Spec 007 Phase 7.
- **Condition**: a world whose combat data names a catalog, and `monsters.json` cannot be read, is not valid JSON or
  is not a list (messages D1 to D3), while a map holds monster glyphs.
- **Reproduction**: catalog without `monsters.json`, monster list `[raider]`, a map with `E` gives
  `combat: monsters.json: cannot be read` and `map 'field': row 0, column 2: unknown character 'E' (use # . @ )`;
  when that map also holds `@`, KI-001 adds a third message.
- **Impact**: one follow-up message per monster cell on every map, for one file error (`MapLayoutParser`
  reports each unknown character separately). Play is not affected (the demo shows
  the data error). This contradicts `specs/007-data-layer/research.md` R4 ("one broken entry does not cause false
  follow-up errors (unknown map characters, ...)"): R4 holds for a broken entry, not for an unusable file.
- **Root cause**: known. `WorldParser._enemy_glyphs` builds the accepted map characters from the effective enemy
  kinds; with `monsters.json` unusable there are none, so `MapLayoutParser` rejects every monster glyph. The unknown
  monster messages (D32) are already suppressed in this case (`CatalogParseResult.unusable`); the map check is not.
- **Status**: not fixed, kept as a known defect (owner decision, 2026-12-21). The option not taken: accepting every
  non-reserved character as a monster start while the catalog has errors (map typos would then show only after the
  catalog is fixed).

### KI-003: A world without maps reports nothing else

- **Found**: 2026-12-21, Spec 007 final review C06 (Codex); the code dates from Spec 002.
- **Condition**: `WorldResource.maps` is empty while other world data has problems: combat data or a catalog with
  errors, sight ranges outside their bounds, or invalid behavior data.
- **Reproduction**: a world with no maps whose catalog has an item with a negative weight gives only
  `the world has no maps`; the catalog message appears only after a map is added.
- **Impact**: the other problems are reported one load later, against FR-017 of Spec 007 ("every problem reported
  together"). Play is not affected (a world without maps never starts).
- **Root cause**: known. `WorldParser.parse` (`scripts/core/world_parser.gd`) returns right after the "no maps"
  message, before the vision checks, `CombatSource.resolve` and `BehaviorParser.parse` run.
- **Status**: not fixed, kept as a known defect (owner decision, 2026-12-21); the empty-world result without other
  data (`tests/core/world_parser_test.gd`) must stay a single message when it is fixed.

## Accepted limitations

Not defects: each was decided on purpose and is recorded where it was decided.

| ID | Limitation | Condition and impact | Recorded in |
| --- | --- | --- | --- |
| KL-001 | A field written twice in one JSON object is not reported | Godot's JSON reader keeps the last value; the first is silently ignored | `specs/007-data-layer/research.md` R1 |
| KL-002 | A fraction too small for a float reads as a whole number | `1.00000000000000001` in a whole-number field is read as `1` without a message | `specs/007-data-layer/research.md` R1, spec FR-023 |
| KL-003 | Not confirmed that an exported game contains `data/catalog/*.json` | No export presets exist yet; if Godot leaves the JSON files out, the exported game shows a data error | `specs/007-data-layer/research.md` R2, `TODO.md` |
| KL-004 | The language hooks cannot make English replies impossible | They run after text is displayed; an English message is sent back once and must be repeated in Chinese | `CLAUDE.md` "Claude Code hooks" |
| KL-005 | Codex project hooks do not run | The VS Code extension has no way to trust `.codex/hooks.json`; Codex follows the manual fallbacks | `AGENTS.md` "Agent specifics", `specs/004-codex-collaboration/evidence.md` |
| KL-006 | Plugin tools stay visible in a Codex review call | `codex exec` shows plugin tools although `mcp_servers={}` is passed; the sandbox stays read-only. Owner accepted the risk on 2026-12-14 | `specs/004-codex-collaboration/evidence.md` (review C02) |
| KL-007 | The Spec 001 `TurnEngine` enemies still stop behind walls | Only the one-map grid demo uses the greedy step; the world demo uses shortest paths since Spec 006 | `specs/architecture.md` "Turn engine" |

## Resolved

| ID | Issue | Fixed by |
| --- | --- | --- |
| KR-001 | GdUnit4 runs ended with warnings about 11 leaked ObjectDB instances and five resources still in use | Spec 006 T056 (snapshot callback disconnected); no such warning since, including the 669-case run of 2026-12-21 |

### KI-008: Spec 008 proposal assumes an optional catalog key

- **Found**: 2026-12-31 during comparison of the authenticated plan with the project.
- **Effect**: Applying the proposed presence check literally would reject valid inline
  combat worlds. The proposed quickstart also assumes a new test runner.
- **Cause**: The proposal used the spec and C11 summary without the source tree.
  CombatResource always defines catalog_dir with an empty default.
- **Resolved**: Spec 008 revision 1 adopts the existing CombatSource mode check
  and GdUnit4 runner. The loading and boundary suites cover null combat,
  inline combat, an invalid catalog path and item references without definitions.
  See [repository checks](../specs/008-inventory-equipment/format-comparison.md).
