# Botch: Test Cases

Status: **v0.2**. Rewritten for the autoload + EventBus layout (`src/autoloads`, `src/rules`,
`src/info`, …). The v0.1 cases covered the old DDD layer, which was removed. Their history is
kept in the run log (§4).

**What gets a test.** A case must back a rule or requirement in [rules.md](rules.md),
[requirements.md](requirements.md) or [roster-draft.md](roster-draft.md), or guard an edge case
where a bug would go unnoticed. Constructors that store fields, defaults, id formats, engine
behaviour (signals emit, scripts parse, scenes load) and stubs don't get tests. Tests are written
against the **docs**: when the code disagrees, the test fails and the mismatch is listed under
Defects (§5) until it's fixed.

**Naming:** `test_<case id>_<req id>_<description>`. The requirement part is only there when the
case checks a rule (see requirements.md §7). For example, `test_ut_win_02_rule_40_good_wins_when_fiend_departs`
is case UT-WIN-02 and backs RULE-40. Searching for either ID finds the case here and the code in
`test/`. The **Req** column lists the requirement, or a section (§) for context only.

**Layers:** `test/unit` is pure logic that doesn't touch the autoloads. `test/integration` goes
through the `GameManager` / `EventBus` autoloads. `test/e2e` drives a whole game (none yet, §3).

Tests are role-agnostic where they can be: they build players from made-up fixture roles and
fixture abilities that copy a documented role's pattern (`test/support/fixtures.gd`). Night order
(UT-NIGHT) and the Librarian (IT-LIB) use real role ids, because the behaviour is defined per role.

**Result legend:** Pass · Fail (reason) · Not run

How to run (from the project folder):

```powershell
& "D:\GameDev\Godot Releases\Releases\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe" --headless -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json -gexit
```

Use `-gdir=res://test/unit -ginclude_subdirs` instead of `-gconfig` to run one layer. After adding
a new `class_name`, run the same exe with `--headless --import` once so Godot registers it.

---

## 1. Unit tests (`test/unit`)

### 1.1 Win check (`src/rules/win_check.gd`): `test/unit/rules/test_win_check.gd`

Seat 0 is the Fiend (Demon) in every game.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-WIN-01 | RULE-30 | Fiend dies | 5 players; Fiend dead | GOOD | Pass |
| UT-WIN-02 | RULE-40 | Fiend departs | Fiend departed (still `alive`) | GOOD | Pass |
| UT-WIN-03 | RULE-31 | Two living with the Fiend | Seats 1–3 dead | EVIL | Pass |
| UT-WIN-04 | RULE-31 | Three living isn't the end | Seats 1–2 dead | NONE | Pass |
| UT-WIN-05 | RULE-32 | Both conditions at once | Fiend dies, leaving 2 living | GOOD | Pass |
| UT-WIN-06 | RULE-40 | Departed aren't living | 2 departed, 1 dead; Fiend + 1 in play | EVIL | Pass |

### 1.2 Voting (`src/rules/voting.gd`): `test/unit/rules/test_voting.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-VOTE-01 | RULE-24 | Half, rounded up | `needed(n)` for 5, 6, 7, 15 | 3, 3, 4, 8 | Pass |
| UT-VOTE-02 | RULE-24 | Below the threshold | 2 votes, 5 living, no earlier nomination | Not on the block | Pass |
| UT-VOTE-03 | RULE-24 | Beats the earlier best | 4 votes after an earlier 3 | On the block | Pass |
| UT-VOTE-04 | RULE-25 | Ties the earlier best | 3 votes after an earlier 3 | Not on the block | Pass |

### 1.3 Who may vote (`src/queries/vote_query.gd`): `test/unit/queries/test_vote_query.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-VQ-01 | RULE-22 | Living player | New query for a living player | Allowed, weight 1 | Pass |
| UT-VQ-02 | RULE-23 | Dead, last vote unused | Dead player | Allowed | Pass |
| UT-VQ-03 | RULE-23 | Dead, last vote spent | Dead, `has_ghost_vote = false` | Not allowed | Pass |
| UT-VQ-04 | RULE-40 | Departed | Departed, last vote unused | Not allowed | Pass |

### 1.4 Living neighbours (`src/rules/seating.gd`): `test/unit/rules/test_seating.gd`

The Lamplighter (rules.md §7) counts a player and their two living neighbours.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-SEAT-01 | §7 | Wraps around | 5 players; seats 0 and 4 | {1, 4} and {0, 3} | Pass |
| UT-SEAT-02 | §7, RULE-40 | Skips dead and departed | 7 players; seats 3–4 dead, 5 departed; seat 2 | {1, 6} | Pass |
| UT-SEAT-03 | | Two in play | Only seats 0 and 2 in play | Seat 2, listed once | Pass |
| UT-SEAT-04 | | Nobody else | Only seat 0 in play | Empty | Pass |
| UT-SEAT-05 | §7 | Dead player chosen | Seat 2 dead; its neighbours | {1, 3} | Pass |
| UT-SEAT-06 | | Not in the game | A player who isn't in the list | Empty (was O-1) | Pass |

### 1.5 Night order (`src/rules/night_order.gd`): `test/unit/rules/test_night_order.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-NIGHT-01 | §8 | Night order, not seat order | Seats: Butler, Librarian, Poisoner; first night | Poisoner, Librarian, Butler | Pass |
| UT-NIGHT-02 | ST-06 | Skips who can't wake | Poisoner dead, Librarian departed, Soldier (never wakes), Empath | Only Empath | Pass |
| UT-NIGHT-03 | RULE-08 | Wakes as the shown role | Drunk shown as Librarian, with Chef and Washerwoman | Washerwoman, Drunk, Chef | Pass |
| UT-NIGHT-04 | §8 | First vs other nights | Monk and Librarian | First night: Librarian. Other nights: Monk | Pass |
| UT-NIGHT-05 | §8 | Works when dead | Dead Ravenkeeper whose ability works when dead; other night | Wakes | Pass |

### 1.6 Team counts (`constants/distribution.gd`): `test/unit/constants/test_distribution.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-DIST-01 | RULE-03 | Rows add up | Every row | One row each for 5–15; each sums to its player count | Pass |
| UT-DIST-02 | RULE-06 | One Fiend | Every row | Demon count is 1 | Pass |
| UT-DIST-03 | RULE-03 | Matches the rules table | Every row vs rules.md (Village → townsfolk, Strays → outsider, Cultists → minion) | Equal | Pass |

---

## 2. Integration tests (`test/integration`)

Each test starts a game with `GameManager.setup` and calls `GameManager.reset()` afterwards.

### 2.1 Kills (`GameManager.kill`): `test/integration/test_kill.gd`

Seat 0 is the Fiend, seat 1 the target.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-KILL-01 | §7 Fiend | Fiend attack | Demon kill on seat 1 | Dead; `player_died(p1, DEMON)` once | Pass |
| IT-KILL-02 | §7 Warden | Protected | Seat 1 PROTECTED; Demon kill | Alive; no `player_died` | Pass |
| IT-KILL-03 | RULE-26 | Protection vs execution | Seat 1 PROTECTED; execution | Dead | Pass |
| IT-KILL-04 | §7 Sentinel | Attack prevented | Seat 1 has a preventing ability; Demon kill | Alive; no `player_died` | Pass |
| IT-KILL-05 | Glossary "Hexed" | Hexed prevention fails | Same, seat 1 hexed | Dead | Pass |
| IT-KILL-06 | | Not in play | Kill seat 1 twice; kill departed seat 2 | One `player_died`; seat 2 untouched | Pass |

### 2.2 What information sees (`Reveal`, `ApparentRoleQuery`): `test/integration/test_reveals.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-REVEAL-01 | RULE-08 | Real role, not shown role | Outsider shown as a Townsfolk role | Role/Team reveals and `Reveal.of` use the real role | Pass |
| IT-REVEAL-02 | RULE-50 | Registers as another role | Minion with a register-as-Village ability (Mimic pattern) | Matches that role, Townsfolk and good; `Reveal.of` gives it | Pass |
| IT-REVEAL-03 | Glossary "Hexed" | Hexed register-as fails | Same Minion, hexed | Registers as the real role and evil | Pass |

### 2.3 Telling information (`GameManager.tell`, `CountInfo`): `test/integration/test_tell.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-TELL-01 | RULE-50 | Healthy gets the truth | Tell a healthy player a count | Storyteller not asked; that info is emitted | Pass |
| IT-TELL-02 | RULE-50 | Hexed gets the Storyteller's pick | Tell a hexed player | Asked once (IMPAIRED_INFO); options start with the truth; the pick is emitted | Pass |
| IT-TELL-03 | §7 Lamplighter | False counts in range | Evil count among 3 players, true count 1 | False counts are exactly 0, 2, 3 | Pass |

### 2.4 Who wakes (`GameManager.can_act`): `test/integration/test_can_act.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ACT-01 | Glossary "Hexed" | Hexed info still acts | Hex an info ability and a plain one | `can_act` true / false; `is_working` false for both | Pass |
| IT-ACT-02 | §8 | Dead players | Dead plain; dead works-when-dead; departed works-when-dead | false / true / false | Pass |

### 2.5 Ability copies (`GameManager.add_player`, `Ability.listen`): `test/integration/test_ability_lifecycle.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ABIL-01 | | One copy per player | Two players share one RoleDef | Separate copies, not the RoleDef's; `me` is each owner | Pass |
| IT-ABIL-02 | | No leaks between games | A listening ability hears a death; reset; new game, another death | The old copy hears nothing more | Pass |

### 2.6 Librarian (`LibrarianAbility`, `OneOfForm`): `test/integration/test_librarian.gd`

BotC Librarian: "one of these two players is a particular Outsider, or none are in play". It
fills the "pinpoint info" gap in roster-draft §2 (not in rules.md yet, see O-3).

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-LIB-01 | | Outsider plus a decoy | Librarian, Washerwoman, Butler, Imp | OneOfInfo: reveal Butler, 2 shown including the Butler, Librarian not shown | Pass |
| IT-LIB-02 | NET-07 | View hides the answer | View of that info | No key says who the match is; `among` in seat order | Pass |
| IT-LIB-03 | | No Outsiders | Librarian, Washerwoman, Imp | CountInfo of Outsiders, 0 | Pass |
| IT-LIB-04 | RULE-08 | Real role | Drunk shown as Chef | Drunk is shown; reveal is Drunk | Pass |
| IT-LIB-05 | Glossary "Register as" | Registers as an Outsider | Spy registering as Butler; no real Outsiders | Spy is shown; reveal is Butler | Pass |
| IT-LIB-06 | RULE-50 | Hexed Librarian | Hexed; Storyteller picks Saint | Offered every script **Outsider** and nothing else; told Saint | Pass |
| IT-LIB-07 | RULE-50 | Hexed, told zero | Hexed; Butler in play; Storyteller picks "none" | CountInfo, 0 | Pass |
| IT-LIB-08 | | Single-player info | IdentityInfo false versions (Ravenkeeper case) | Include Imp and Washerwoman, not Butler | Pass |
| IT-LIB-09 | | No room for a decoy | Librarian and Butler only | Only the Butler shown | Pass |

### 2.7 One Storyteller decision (`OneOfForm`, `GameManager.tell_form`): `test/integration/test_one_of_form.gd`

Washerwoman (the receiver), Chef, Empath, Poisoner, Imp.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-FORM-01 | | Healthy: one decision | Storyteller picks Empath, seats 2 and 4 | Asked once; told exactly that | Pass |
| IT-FORM-02 | RULE-50 | Hexed: one decision | Hexed; picks Chef, shows the Poisoner and Imp | Asked once, no second prompt; told exactly that | Pass |
| IT-FORM-03 | | Nothing to choose | No Outsiders in play; one Minion with everyone shown | Not asked | Pass |
| IT-FORM-04 | RULE-50 | No lies when healthy | Picks Chef without showing the Chef | Error logged; a true answer is told instead | Pass |
| IT-FORM-05 | RULE-04 | Own role, hexed | Hexed Washerwoman | Washerwoman isn't offered and isn't valid | Pass |
| IT-FORM-06 | RULE-04 | Own role, registered | Minion registers as Washerwoman | Not offered, not a match | Pass |
| IT-FORM-07 | RULE-50 | Truth available when hexed | Read and change a hexed form | Starts true; `matches` shows the truth; `is_true` tells them apart | Pass |
| IT-FORM-08 | | Wrong players | Too few, too many, a repeat, the receiver | Not valid | Pass |
| IT-FORM-09 | | Scales | 3 players shown | Told 3 players, in seat order | Pass |

### 2.8 Washerwoman and Investigator: `test/integration/test_one_of_roles.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ROLE-01 | | Washerwoman | One other Townsfolk in play | Told that Townsfolk role, with them shown | Pass |
| IT-ROLE-02 | | Investigator | One Minion in play | Told that Minion role, with them shown | Pass |
| IT-ROLE-03 | Glossary "Register as" | No visible Minion | The only Minion is a Spy registering as Butler | CountInfo of Minions, 0 | Pass |

---

## 3. End-to-end tests (`test/e2e`)

**None yet.** No game runs end to end: `run_night`, `execute`, `count_votes` and `check_win` are
stubs and there's no phase loop. The v0.1 "main scene boots" cases only tested Godot, so they were
dropped. First case to write once the flow exists:

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| E2E-GAME-01 | RULE-26, RULE-30 | Good wins by execution | Scripted 5-player game through `GameManager`: first night, day, execute the Fiend | `game_over(GOOD)` emitted, phase is GAME_OVER | Not written |

---

## 4. Run log

**Run 1: 2026-11-20**, branch `test/roles` @ `d4907cf`, Godot 4.6.3 headless, GUT 9.6.1. v0.1
cases (old layout): 109 tests, all passing.

**Run 2: 2026-11-20**, branch `feat/roles` @ `2a51b4f` + layer/naming changes. v0.1 cases:
109 tests, all passing.

**Run 3: 2026-12-18**, branch `feat/logic` (uncommitted), Godot 4.6.3 headless, GUT 9.6.1. v0.2 cases.

| Layer | Scripts | Tests | Passing | Failing | Asserts |
| --- | ---: | ---: | ---: | ---: | ---: |
| Unit | 6 | 28 | 26 | 2 | 58/66 |
| Integration | 6 | 25 | 25 | 0 | 72/72 |
| **Total** | **12** | **53** | **51** | **2** | **130/138** |

Both failures are known defects: UT-DIST-03 (D-1) and UT-NIGHT-05 (D-2). Godot's "resources still
in use at exit" warning also shows on a bare GUT run, so it isn't from these tests.

**Run 4: 2026-12-19**, branch `feat/logic`, same setup, after the RULE-03 table change (D-1) and the
`wake_list` fix (D-2). Unit and integration were also run on their own, as the CI matrix does.

| Layer | Scripts | Tests | Passing | Failing | Asserts |
| --- | ---: | ---: | ---: | ---: | ---: |
| Unit | 6 | 28 | 28 | 0 | 66/66 |
| Integration | 6 | 25 | 25 | 0 | 72/72 |
| **Total** | **12** | **53** | **53** | **0** | **138/138** |

**Run 5: 2026-12-19**, branch `feat/info-form` (uncommitted), same setup, after `OneOfForm` and the
Washerwoman and Investigator.

| Layer | Scripts | Tests | Passing | Failing | Asserts |
| --- | ---: | ---: | ---: | ---: | ---: |
| Unit | 6 | 28 | 28 | 0 | 66/66 |
| Integration | 8 | 37 | 37 | 0 | 106/106 |
| **Total** | **14** | **65** | **65** | **0** | **172/172** |

**Mutation checks** (each change made, suite run, change reverted):

| Change | Caught by |
| --- | --- |
| `is_working` ignores POISONED | IT-ACT-01, IT-KILL-05, IT-REVEAL-03 |
| `GameManager.reset` doesn't stop listeners | IT-ABIL-02 |
| `OneOfForm` offers the receiver's own role | IT-FORM-05 |
| `OneOfForm` accepts false answers for a healthy player | IT-FORM-04 |
| `tell_form` goes through `tell` | IT-FORM-02 |

## 5. Defects and observations

### Defects

| # | Area | Defect | Test |
| --- | --- | --- | --- |
| D-1 | `constants/distribution.gd` | Resolved: RULE-03 in rules.md now uses the official BotC table, which the code already had. Open: keys are `String` while every other id is a `StringName`. | UT-DIST-03 |
| D-2 | `NightOrder.wake_list` | Resolved: dead players now wake when their real ability works when dead (§8); departed players never wake. Hexed gating stays in `run_night` (`can_act`). | UT-NIGHT-05 |

### Observations

| # | Area | Observation | Suggested action |
| --- | --- | --- | --- |
| O-1 | `Seating.living_neighbours` | Resolved: a player who isn't in the list now gets `[]`. | Covered by UT-SEAT-06. |
| O-3 | Roles | The code uses BotC names (Librarian, Butler, Imp, Poisoner…); rules.md uses botch names (Village/Strays/Cultists/Fiend, Hexer, Archivist…). The Librarian and Ravenkeeper aren't in the docs at all. | Align the constants with rules.md, or add the roles to it. |
| O-4 | Hexed info | Resolved: a hexed Librarian can be told a pair or "zero" either way. False roles still only come from the script. | Covered by IT-LIB-06 and IT-LIB-07. |
| O-5 | `WinCheck` | Checks `role.team == DEMON` on the real role, so a future role change (roster-draft: Vessel, Possession) is picked up automatically, but registering as the Fiend isn't. That's correct for win checks. | None; noted for the Vessel work. |

### Not covered yet (stubs or not built)

`GameManager.run_night`, `execute`, `count_votes`, `check_win`, phase changes, `VoteRound` usage,
RULE-21 (one nomination each), RULE-23 spending the last vote, and everything in requirements.md
(lobby, networking, movement, voice). They get cases when they're built.
