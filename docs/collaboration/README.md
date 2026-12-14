# Claude and Codex Collaboration: Decision Process

The owner introduced Codex (OpenAI, VS Code extension) on 2026-12-14 and asked for two independent collaboration
proposals, one by Claude and one by Codex, a cross-review of each by the other, and a comparison for the owner to
decide. Work happens on the setup branch `setup-codex-collaboration`.

Numbering note: these files are dated history. Where they say "Spec 004" for a game topic, they mean field of view,
which is Spec 005 since the roadmap was renumbered by topic (Spec 004 is this collaboration; see
`specs/004-codex-collaboration/research.md` R18).

| Step | Who | File | Rule |
| --- | --- | --- | --- |
| 1 | Claude | [claude-proposal.md](claude-proposal.md) | written without reading Codex's proposal |
| 2 | Codex | `codex-proposal.md` | written without reading `claude-proposal.md`; prompt in [prompts.md](prompts.md) step 2 |
| 3 | Codex | `codex-review-of-claude.md` | after step 2; prompt in [prompts.md](prompts.md) step 3 |
| 4 | Claude | `claude-review-of-codex.md` | after step 2 |
| 5 | Claude | `comparison.md` | a neutral side-by-side table of both proposals and both reviews, with the points the owner must decide; Codex checks that its proposal is represented fairly (prompt step 5) |
| 6 | Owner | `decision.md` | the chosen division of work; the setup work follows from it |

Both proposals use the same sections, so they can be compared line by line: starting point, principles, division
of work, setup work, rollout and evaluation, risks, questions for the owner.
