# BotCh

[![CI](https://github.com/padastevefrancisking/botch/actions/workflows/ci.yml/badge.svg)](https://github.com/padastevefrancisking/botch/actions/workflows/ci.yml)

An online social-deduction game for 5–15 players and a Storyteller, made in Godot 4.6. It plays
**Trouble Brewing** from [Blood on the Clocktower](https://wiki.bloodontheclocktower.com), with
players walking around a town and talking by proximity voice chat.

## Status

In development. A whole game can be played on screen, without a town to walk around in or voice yet.

| Part | State |
| --- | --- |
| All 22 Trouble Brewing roles | Done |
| Setup, phases, nights, nominations, voting, information, players leaving, win rules and game log | Done |
| Networking | Done, and tried by friends on two different networks. Rooms go through the online [room service](server/room-service/README.md) |
| Main menu and lobby | In progress: create or join a room, choose the Storyteller, the roles, the number and order of the seats, the phase lengths and your character, and start |
| Game screens | Done: a whole game from the first night to the end, with the Storyteller's tools, the log, sounds and a menu. Next, the players walk around a town |
| Movement, voice | Not built |

## Docs

| File | What it covers |
| --- | --- |
| [docs/rules.md](docs/rules.md) | The game rules, each with an ID such as `RULE-24` |
| [docs/requirements.md](docs/requirements.md) | Networking, lobby, Storyteller tools, movement and voice |
| [docs/test-cases.md](docs/test-cases.md) | Every test case, its result, and known defects |

## Layout

| Path | What goes there |
| --- | --- |
| `constants/` | Ids and fixed values: roles, teams, phases, statuses, team counts |
| `src/autoloads/` | `GameManager` (the game's state and rules), `EventBus` (signals about what happened) and `Network` (the room this computer is in) |
| `src/abilities/` | The `Ability` base class, and one script per role in `roles/` |
| `src/components/` | Reusable nodes: the phase timer and the game log |
| `src/data/` | What a role, a player, a vote and a room are made of |
| `src/net/` | What the host does with the requests people send it, what it shows each of them, and the ways to connect (`Transport`) |
| `src/rules/` | Rules with no state: night order, seating, vote counts, win checks |
| `src/queries/` | Questions abilities can change the answer to, such as who may vote |
| `src/info/` | What players are told, and the forms the Storyteller fills in (`forms/`) |
| `src/reveals/` | What an ability sees about a player: role, team or alignment |
| `src/ui/` | The scripts of the screens in `scenes/ui/` |
| `server/room-service/` | The small online service that turns room codes into rooms |
| `tools/` | Scripts that build the game and check the result |
| `scenes/`, `assets/` | Screens and their theme, maps, art, shaders and sound |
| `test/unit/` | Rules on their own, without the autoloads |
| `test/integration/` | Abilities and rules through `GameManager` and `EventBus` |
| `test/e2e/` | Whole games |
| `test/support/` | Fixtures and helpers for the tests |

## Running tests

Open the project in Godot 4.6 once so it imports everything, then use the GUT panel. From a
terminal:

```bash
godot --headless -s addons/gut/gut_cmdln.gd
```

To run one layer, add `-gdir=res://test/unit`. After adding a new `class_name`, run
`godot --headless --import` first.

The online e2e tests also need [Node](https://nodejs.org) 18 or newer. The room service has its own
tests: run `npm test` in `server/room-service`.

A pending test is for something that isn't built yet. It's reported without failing.

CI also checks the code style:

```bash
pip install "gdtoolkit==4.8.0"
gdlint src test constants
gdformat --check src test constants
```

## Workflow

1. Open an issue. Its acceptance criteria become your tests.
2. Branch from `develop`: `feat/short-name`, `fix/short-name` or `docs/short-name`.
3. Red: write a failing test named after its case and rule. Green: make it pass. Refactor. Commit.
4. Open a PR into `develop`. CI runs the lint checks, all three test layers and the room service's
   tests, and exports the game.
5. Merge when it's green.

## Building the game

This makes `build/BotCh-<version>-windows.zip` and `build/BotCh-<version>-web.zip`, with the game and
the licences that have to come with it. It needs Godot's export templates (Editor > Manage Export Templates):

```powershell
powershell -ExecutionPolicy Bypass -File tools/build.ps1 -Godot "C:\path\to\Godot_console.exe"
```

- The version is `config/version` in `project.godot`. Raise it for every build you send to someone.
- `export_presets.cfg` leaves out the tests, tools and unused music. To use another track, remove it
  from `exclude_filter` there.
- The web version needs a web server, such as an [itch.io](https://itch.io) page of the kind HTML. Opening its
  `index.html` from a folder doesn't work.
- CI exports and starts the game on every pull request.

Builds are only shared with friends for now. The **CD** workflow only starts by hand, and makes a draft
release that nobody else can see until it's published.

## Credits

- Art, sounds and music: [Ninja Adventure](https://pixel-boy.itch.io/ninja-adventure-asset-pack) by
  Pixel-boy and AAA (CC0). The music from it:
  - Menu: Manor
  - Night: Lost Village, Temple, The Cave, Mystical
  - Talks: Dream, Chill, Peaceful, Clearing
  - Discussion and nominations: Ruins, Tension, Dungeon, Curse
  - Good wins: End Theme 2
- Music when evil wins: [Orcs Victorious](https://opengameart.org/content/orcs-victorious) by bobjt (CC0),
  after [evil entrance chords](https://freesound.org/s/653663/) by tams_kp (CC0)
- Bell: [Old Church Bell](https://freesound.org/s/633208/) by igroglaz (CC0)
- Fonts: [m5x7](https://managore.itch.io/m5x7) by Daniel Linssen (CC0), and Jacquard 12 and 24 by the
  [Soft Type Project](https://github.com/scfried/soft-type-jacquard) ([licence](assets/Fonts/LICENSE.txt))
