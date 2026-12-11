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

## Build

```sh
make build   # acme -f cbm -o warp-junction.prg main.asm
make run     # in VICE (x64sc)
```

Or open the folder in the dev container (`.devcontainer/`): it has the same toolchain as the pipeline.

## Licence

MIT, see [LICENSE](LICENSE).
