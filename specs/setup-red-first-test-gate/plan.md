# Red-first and Agent Hub integration

## Design Delta

Game state, scenes, save data and the catalog in ../../specs/architecture.md stay unchanged.
Use the existing setup branch, local review relay and shared check registry for bootstrap.
Preserve Git's proposed tree even when the worktree differs. Store private red observations
under .dev, independently of later green reports. Validate project-relative suite names,
function names and file hashes against the common ancestor and the proposed content.
Python unittest and GdUnit JUnit results must identify individual failures. Never count a
loader error as an assertion. Use a pre-edit hook for Claude and a manual path check elsewhere.

Keep the live Hub outside this checkout. Inspect its release, effective roles, workflow and
checkpoint prerequisites before using StartHub. Exercise enrollment in isolation first.
The release binds a single spec to a root, so a disposable probe cannot authorize production
enrollment. Preserve mandatory Git branch creation. Use independent reviewers and record
actual receipts separately from proposed roadmap checks. Retain all existing CI jobs.
