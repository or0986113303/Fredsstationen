# Contract: review call (`tools/review_call.py`)

The writer asks the reviewer for a review in its own session (User Story 4, FR-020 to FR-026, research.md R86):

```text
py -3.15 tools/review_call.py --reviewer codex|claude --stage expectations|design-review|final-review
    --ask <text> [--scope <path>...] [--timeout <seconds>]
```

Steps, in order:

1. Find the repository root and branch; refuse outside git, on `develop` or `main`, or under `FRED_HANDOFF`.
2. Record the revision: HEAD and `worktree` (data-model.md `ReviewCall`). The round is the next free number of
   `.dev/reviews/<branch>-<stage>-<n>.md`.
3. Build the prompt: you are the read-only reviewer of this branch; follow `AGENTS.md`; the ask; the scope; the
   earlier review and response files of the stage (reuse their ids); end with one Traditional Chinese status line and
   the review table of contracts/review-files.md in a fenced `text` block; if a tool or command is refused, say so.
4. Run the reviewer once, from the repository root, with `FRED_HANDOFF=review` (hooks exit at once) and the output in a
   temporary folder outside the checkout:
   - Codex: `codex.exe exec -C <root> -s read-only --ephemeral -c mcp_servers={} -c web_search="disabled" -o <tmp>/last.md <prompt>`
   - Claude: `claude.exe -p <prompt> --output-format json --permission-mode dontAsk --tools Read,Grep,Glob
     --setting-sources "" --strict-mcp-config`
   The bundled executable is the newest `openai.chatgpt-*` / `anthropic.claude-code-*` VS Code extension's; the
   environment variable `FRED_CODEX_CLI` / `FRED_CLAUDE_CLI` overrides it.
5. Record the revision again. A different revision: outcome `changed`, no review file, exit 3.
6. Take the last fenced `text` block of the final message that holds a table with the header of the review file. None:
   outcome `no-table`, no review file, exit 4. A valid table with no row is a clean review, recorded with exit 0.
   A missing CLI, a non-zero exit or the time limit
   (default 1800 s): outcome `failed`, no review file, exit 2.
7. Write the review file with exclusive create (contracts/review-files.md): the header line, the line with reviewer,
   branch, HEAD, worktree and scope, then the table rows. Print the status line, the path and the open ids; exit 0.

Nothing is retried, nothing runs in the background, nothing is committed or published. The writer answers the review
in its response file in the same session; a third-round id is escalated to the owner (FR-024).
