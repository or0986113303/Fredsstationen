# Owner decision on the Claude and Codex collaboration

2026-12-14 · based on [comparison.md](comparison.md) (with the Codex check)

| # | Decision |
| --- | --- |
| Division of work | one writer per spec, an independent reviewer who does not edit the writer's branch (agreed by both proposals) |
| D1 | The setup work is a numbered tooling spec through the full Spec Kit flow (no constitution amendment). It takes Spec 004; field of view and the later game specs move up by one (field of view becomes Spec 005) |
| D2 | Review findings go to local, git-ignored files `.dev/reviews/`; the writer reads them directly, the owner only says that a review is ready |
| D3 | Isolation only for reproductions that write files: a disposable `git worktree` at the reviewed revision; routine read-only review needs no second checkout (converged) |
| D4 | One rule book: `AGENTS.md` shared, `CLAUDE.md` imports it and adds the Claude Code specifics, tested in Claude Code first; a narrow check (explicit links, skill parity) (agreed by both) |
| D5 / pilot | The tooling spec itself is the dry run: installing and setting up the development environment, the hooks and the agent settings. Claude writes it, Codex reviews it, including the corrections already made on this topic |
| D6 | The commit trailer names the writer (Claude or Codex); the author address stays the owner's noreply address |
| D7 | Open: Claude lists its private working rules; the owner approves which become shared rules in the public repository |
