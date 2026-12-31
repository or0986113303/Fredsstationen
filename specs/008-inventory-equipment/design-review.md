# Spec 008 independent design review

The first reviewer requested revision of [the amendment](design-amendment.md).
The second reviewer passed it. All three source files matched at completion.
The following cases are proposed for the next plan revision. They have not
been run or approved. IDs below follow the first reviewer's finding order.

## D01 Accepted (high) — distinguish ticking from clearing

Start two independent runs with four remaining ticks on a weapon-only skill X.
Keep a learned skill Y at seven ticks as a control. All actions below spend
one turn unless explicitly refused. Observe the timers by skill ID.

| Run | Action | X | Y | X visible |
| --- | --- | --- | --- | --- |
| Both | Remove the weapon | 3 | 6 | No |
| A | Equip it immediately | 2 | 5 | Yes |
| A | Attempt X while cooling down | 2 | 5 | Yes |
| B | Wait once | 2 | 5 | No |
| B | Wait again | 1 | 4 | No |
| B | Equip it | 0 | 3 | Yes |

In A the attempt must report cooldown and spend no turn. In B make all
other prerequisites valid and check that X is usable. Repeat with a change
in numbered slot order. A cleared timer or a slot-based timer must fail.

## D02 Accepted (medium) — fatal equipment turn

Use fixed seeds and a one-HP player. Choose an attacker that hits lethally
after armor removal. Schedule one pursuer due this turn on a free cell and
a second enemy after the attacker. Begin with a learned cooldown of four.
Observe state_changed only during the action.

- Assert that the first hit uses unarmored stats and the player dies.
  The second enemy does not act. The pursuer remains in transit with its
  original due turn and does not appear on the destination map.
- Assert cooldown three, one turn increment and one signal. The signal
  observer must see the final state. Compare both saved RNG states to a
  seeded control with the same effective defense and a normal fatal wait.
  Confirm the control consumes combat randomness.
- Repeat with enough HP to survive. The due pursuer must arrive. This
  distinguishes skipped arrival on defeat from a broken arrival fixture.

## D03 Accepted (medium) — loader matrix

Vary one field of a valid catalog fixture per GdUnit4 case. Require
`WorldParseResult.world == null` and an error identifying the affected
entry and reason. Check the player for missing, zero, negative and fractional
limits and an initial load one unit above capacity. Check pickup records
for unknown IDs, blocked cells, coordinates outside either map edge, and
counts of zero, minus one and 1.5. Check a weapon skill costing 13 against
maximum stamina 12. No failed parse may start a playable session.

Positive controls include load exactly at the limit, skill cost 12 and a
walkable cell with 103 units of A (stack limit 50) followed by one B.
Expect ordered stacks A50, A50, A3, B1 on that cell and unchanged definitions.
Retain all [legacy controls](compatibility.md).

## D04 Accepted (medium) — independent sessions and restart

Instantiate A and B from shared definitions. Take deep value snapshots of
the definitions and each starting state. In A pick up a weapon and supplies,
equip it, pay for its skill, cross a map exit and drop supplies. After each
action compare B with its snapshot, including pack, both slots, cooldowns,
ground stacks on every map, position, turn and RNG states. Definitions must
remain equal. Assert the expected changes in A so no-op commands cannot pass.

Restart A from the same seed. Compare its possessions, ground stacks, timers
and turn with its start, then change A again. B and shared definitions must
still match their original snapshots.
