# Implementation plan for tooling limits

Branch `setup-tooling-limits` · [Requirements](spec.md) · 2026-12-31

## Summary and technical context

Add a short section in AGENTS.md under Shared working rules. CLAUDE.md already includes it. No runtime, configuration, permission or persistence changes. The owner approved local setup review outside product numbering. Keep Spec 009 paused.

## Design Delta

[Current behavior](legacy-design.md) leaves incidental investigation open-ended. The new section caps it while preserving required gates. See [format comparison](format-comparison.md). No change to the game architecture in ../architecture.md.

## Decisions

1. Start with the operating procedure. Use elapsed minutes for incidental preparation and tool diagnosis. Include optional wait time. Limit optional commands to the remaining budget. Check available history on resumption and disclose unknown usage. Avoid speculative diagnostics when totals cannot be established.
2. Stop at the earliest applicable threshold. Three minutes covers preparation for one outcome. Five covers an incident including related preparation. Fifteen covers combined daily overhead, counting overlap once. Track one root issue across changed messages. The third independent diagnostic query stops further attempts.
3. Allow one corrected safe retry before any limit, subject to stricter rules. Preserve unknown outcomes. Do not repeat dispatches, charges or state changes with uncertain results.
4. Summarize the blocker, available timing and decision in chat. Continue independent authorized work. Require explicit authorization to extend the budget or investigate another project.
5. Explicitly required prerequisites, checks, reviews and one mandatory failure-log read and cause report are exempt from time and query limits. At exhaustion read the required log, report findings or uncertainty, keep failed gates blocked and stop optional diagnosis. Fix game defects normally. Reuse evidence only under the existing check rules.

## Constitution and validation

Documentation only. No core tests, data models, interfaces, new hooks, telemetry, separate skills or persistent logs. No change to mandatory reviews, checks, permissions or session evidence. Compare against the examples in spec.md and verify the shared include. Run the existing applicable checks after implementation. Owner approval precedes editing AGENTS.md. Revert only the policy section to roll back.
