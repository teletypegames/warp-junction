# Warp Junction

A hyperspace traffic control game for the Commodore 64: flip the polarity of jump gates, keep the ship queues short, let couriers through and chase the daily challenge on the online leaderboard.

A Commodore 64 game, built and published by WarpEngine: every push to the default branch builds it,
a version tag releases it.

## How it plays

- A star system on one screen: hyperspace lanes run between the edges, and where they cross stands a jump gate.
- A gate lets ships through on one axis at a time. Move the cursor from gate to gate and press fire to flip its polarity; while it flips, both axes are closed for a moment.
- Ships enter at the edges and head for an exit; they turn at gates, but never collide.
- A queue longer than the limit fills the gate's overload meter, a short one drains it. A full meter collapses the gate and ends the level.
- Get the level's quota of ships through to win it.

## Online leaderboard

On a C64 Ultimate with its Command Interface and network turned on, the game calls Warp Junction BBS
(`telnet teletypegames.org 2339`) through the Ultimate's network target (`net.asm`):

- **Daily challenge**: the day's map comes from the board, and the game you play goes back to it.
- **Endless shift**: the score goes up after the local top 10.
- **Leaderboard**, then `N`: the network's lists of the endless shift and of today, and a six-letter code.
  Type it on the board under *Link my game*, logged in, and your account's name stands for your game.

The game sends its flips (the replay), not just a score: the board plays them through again with the
same rule book (`tools/wj verify`) and counts only what that gives. The game keeps its token in `WJ.SAVE`.
Without the network the campaign, the endless shift and the local top 10 work as before; with no Command Interface (a plain C64, or an Ultimate with it switched off) the menu leaves out the daily challenge.

For a test board elsewhere, build with `-DNETHOST=1 -I <folder>`, the folder holding `nethost.asm`
with the host as `!text "<host>", 0`.

## Build

```sh
make build   # acme -f cbm -o warp-junction.prg main.asm
make run     # in VICE (x64sc)
make check   # the rule book's tests and the levels against the generator
make selftest  # the 6502 rules against the Go rules, in VICE (selftest.png)
```

Or open the folder in the dev container (`.devcontainer/`): it has the same toolchain as the pipeline.

## Licence

MIT, see [LICENSE](LICENSE).
