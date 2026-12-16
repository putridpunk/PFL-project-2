# PFL-project-2

Second project for PFL @ L.EIC FEUP: a single-player version of
[Baba is You](https://hempuli.com/baba/) in Prolog.

The game engine was provided. The work in this repository is the four missing
predicates, which live in `baba_base.pl`.

## Files

| File | Content |
|------|---------|
| `baba_base.pl` | Game engine plus the four implemented predicates and two auxiliary ones. |
| `baba_levels.pl` | Level maps (`level_map/2`), provided with the assignment. Must be in the same folder as `baba_base.pl`. |
| `tests.pl` | Hand-built test boards (`board/2` facts) and the `run_tests/0` runner for the four predicates. |

## Implemented predicates

All of them read the rules from the `property/2` facts created by
`update_properties/1`; none looks at text pieces on the board.

- `game_won(+Board)`: succeeds if some cell holds an object with the property
  `you` and an object with the property `win`.
- `game_lost(+Board)`: succeeds if no object on the board has the property
  `you` (this also covers the case where no type has it).
- `handle_sink(+Cell, -NewCell)`: a cell with a `sink` object and at least one
  other piece (object or text, including another sink object) becomes
  `[empty/o]`. A sink object alone, or a cell without one, is unchanged.
- `handle_defeat(+Cell, -NewCell)`: if the cell holds a `defeat` object, the
  objects with the property `you` are removed and everything else stays.
  Otherwise the cell is unchanged. If nothing would be left, the result is
  `[empty/o]`.

Auxiliary predicates: `has_prop/2` (a cell holds an object with a given
property) and `is_you/2` (a piece is an object with the property `you`).

## Running the game

Requires SWI-Prolog. From this folder:

```
swipl baba_base.pl
?- start.
```

Choose a level (1-13), then move with `w a s d` and undo with `u`.

`baba_base.pl` loads `library(clpfd)` because SWI-Prolog defines `transpose/2`
there.

## Running the tests

```
swipl
?- consult('baba_base.pl'), consult('tests.pl'), run_tests.
```

Each line prints `ok` or `FAIL`. Loading `tests.pl` redefines `board/2` (the
test boards replace the level loader), so restart Prolog and load only
`baba_base.pl` to play.

Tests cover both success and failure for each predicate: victory, no victory
(pieces in different cells, no `win` rule), defeat with and without a `you`
object, and the sink and defeat cases above (alone, with another piece, with
text, with two sink objects).
