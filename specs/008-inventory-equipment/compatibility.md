# Spec 008 amendment to FR-003 — worlds without a catalog

Approved 2026-12-31. This amendment resolves C11 and the deferred question
in the clarification receipt. It governs the scope of [FR-003](spec.md)
and all inventory actions in Spec 008. The original receipt remains unchanged.

Inventory, equipment and the positive carry limit requirement apply only to
worlds with a catalog. In a catalog world, missing or invalid player settings
must still fail validation. A broken catalog reference cannot disable validation.

Worlds without a catalog retain their existing behavior under
[Spec 007 FR-021](../007-data-layer/spec.md). They require no carry limit.
Inventory input opens no panel, changes no state and spends no turn.

## Acceptance

1. Start a world with valid inline Spec 003 combat and no catalog or carry
   limit. Try inventory input. Verify that the turn, combat state and position
   stay unchanged and that the next ordinary action works as before.
2. Repeat in the single-map demo without catalog settings. Verify that no
   panel opens, no turn passes and movement still works.
3. Start a catalog world with a missing, zero or negative carry limit. Each
   case must fail before play. A valid positive limit enables inventory
   when the other startup checks pass.
