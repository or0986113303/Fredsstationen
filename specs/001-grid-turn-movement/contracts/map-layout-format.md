# Contract: Map Layout Format

The format of `MapLayoutResource.rows` (`data/maps/*.tres`), read by `MapLayoutParser.parse(rows)`.

## Characters

| Character | Cell |
| --- | --- |
| `#` | wall |
| `.` | floor |
| `@` | floor, the player's start (exactly one) |
| `E` | floor, an enemy's start (zero or more; their reading order is the turn order) |

Example (the shape of the demo map, shortened):

```text
##########
#@.......#
#..##....#
#......E.#
#.E......#
##########
```

## Errors

`parse` returns every problem it finds, each as one English message; the layout is `null` when there is any.

| Problem | Message (shape) |
| --- | --- |
| no rows | `the map has no rows` |
| a row of a different length | `row R has L cells, expected W (the length of row 0)` |
| an empty first row | `row 0 is empty` |
| an unknown character | `row R, column C: unknown character 'X' (use # . @ E)` |
| no player start | `the map has no player start '@'` |
| more than one player start | `row R, column C: a second player start '@' (the first is at row R0, column C0)` |
| larger than the screen | `the map is W x H cells; at most 40 x 22 fit the screen` |

Actors on walls, outside the map or on one cell together cannot be written in this format (each cell holds one
character), so they need no message.

Rows and columns in messages count from 0.
