# Slash the Jungle (codename Rootbound Heroes)

A 2.5D side-view delve-and-retreat incremental for Roblox, built for phones first. You walk right and cut vines while your Spore meter drains. Walk back to bank your coins before it runs out, or lose the whole bag. Coins buy upgrades, heroes add damage, and a root boss guards each zone. The game is inspired by the indie game GrassChopper and contains only original characters.

**Status:** the design is complete and reviewed, and no game code exists yet. The next step is milestone M1.

## Where things are

| Path | What |
|---|---|
| [docs/gdd/00-master.md](docs/gdd/00-master.md) | Game design: the master file, including "The edge" guardrails; files 01–15 cover each system |
| [docs/designs/slash-the-jungle-v1.md](docs/designs/slash-the-jungle-v1.md) | The build design: every module, its API and its check |
| [src/shared/Config/Economy.json](src/shared/Config/Economy.json), [tools/econ_sim.py](tools/econ_sim.py) | Every number, and the simulator that tests them (`python tools/econ_sim.py --test`, `python tools/econ_sim.py 30 10`) |
| [docs/research/](docs/research/) | Market and platform research and the sim results; [build-refs/](docs/research/build-refs/README.md) holds the sourced API references for builders |
| [conductor/](conductor/) | Product, tech stack, workflow and the milestone tracks M1–M5 |
| [docs/LESSONS.md](docs/LESSONS.md) | Mistakes made so far and the rule each one produced; read this first |
| [reviews/](reviews/) | Archived review rounds |

## Build

Rojo 7 syncs `src/` into Roblox Studio. The rules for builders are in [CLAUDE.md](CLAUDE.md) and [conductor/workflow.md](conductor/workflow.md).
