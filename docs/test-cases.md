# BotCh: Test Cases

Status: **v0.2**. Rewritten for the autoload + EventBus layout (`src/autoloads`, `src/rules`,
`src/info`, …). The v0.1 cases covered the old DDD layer, which was removed. Their history is
kept in the run log (§4).

**What gets a test.** A case must back a rule or requirement in [rules.md](rules.md)
or [requirements.md](requirements.md), or guard an edge case where a bug would go
unnoticed. Constructors that store fields, defaults, id formats, engine behaviour (signals emit,
scripts parse, scenes load) and stubs don't get tests. Tests are written against the **docs**: when the
code disagrees, the test fails and the mismatch is listed under Defects (§5) until it's fixed.
Behaviour that isn't built yet gets a pending test, so it isn't forgotten.

**Naming:** `test_<case id>_<req id>_<description>`. The requirement part is only there when the
case checks a rule (see requirements.md §7). For example, `test_ut_win_02_rule_40_good_wins_when_demon_departs`
is case UT-WIN-02 and backs RULE-40. Searching for either ID finds the case here and the code in
`test/`. The **Req** column lists the requirement, or a section (§) for context only.

**Layers:** `test/unit` is pure logic that doesn't touch the autoloads. `test/integration` goes
through the `GameManager` / `EventBus` autoloads. `test/e2e` drives a whole game (§3).

Tests are role-agnostic where they can be: they build players from made-up fixture roles and
fixture abilities that copy a documented role's pattern (`test/support/fixtures.gd`). Night order
(UT-NIGHT) and the role tests (IT-LIB, IT-FORM, IT-ROLE, IT-EMP, IT-CHEF, IT-ID, IT-FT, IT-UND,
IT-MONK, IT-RAVEN, IT-VIRGIN, IT-SLAYER, IT-SOLDIER, IT-MAYOR and §2.21 onwards) use real BotC role
ids, because the behaviour is defined per role. Tests across several roles start games with the real
abilities (`test/support/trouble_brewing.gd`) and follow the examples on the
[BotC wiki](https://wiki.bloodontheclocktower.com).

**Result legend:** Pass · Fail (reason) · Pending (a known defect, or not built yet: the test
reports it without failing) · Not run

How to run (from the project folder):

```powershell
& "D:\GameDev\Godot Releases\Releases\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe" --headless -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json -gexit
```

Use `-gdir=res://test/unit -ginclude_subdirs` instead of `-gconfig` to run one layer. After adding
a new `class_name`, run the same exe with `--headless --import` once so Godot registers it.

---

## 1. Unit tests (`test/unit`)

### 1.1 Win check (`src/rules/win_check.gd`): `test/unit/rules/test_win_check.gd`

Seat 0 is the Demon in every game.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-WIN-01 | RULE-30 | Demon dies | 5 players; Demon dead | GOOD | Pass |
| UT-WIN-02 | RULE-40 | Demon departs | Demon departed (still `alive`) | GOOD | Pass |
| UT-WIN-03 | RULE-31 | Two living with the Demon | Seats 1–3 dead | EVIL | Pass |
| UT-WIN-04 | RULE-31 | Three living isn't the end | Seats 1–2 dead | NONE | Pass |
| UT-WIN-05 | RULE-32 | Both conditions at once | Demon dies, leaving 2 living | GOOD | Pass |
| UT-WIN-06 | RULE-40 | Departed aren't living | 2 departed, 1 dead; Demon + 1 in play | EVIL | Pass |

### 1.2 Voting (`src/rules/voting.gd`): `test/unit/rules/test_voting.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-VOTE-01 | RULE-24 | Half, rounded up | `needed(n)` for 5, 6, 7, 15 | 3, 3, 4, 8 | Pass |
| UT-VOTE-02 | RULE-24 | Below the threshold | 2 votes, 5 living, no earlier nomination | Not on the block | Pass |
| UT-VOTE-03 | RULE-24 | Beats the earlier best | 4 votes after an earlier 3 | On the block | Pass |
| UT-VOTE-04 | RULE-25 | Ties the earlier best | 3 votes after an earlier 3 | Not on the block | Pass |
| UT-VOTE-05 | RULE-24, RULE-25 | How many the next nominee needs | 5 living, after 0, 1, 3 and 4 votes | 3, 3, 4, 5 | Pass |

### 1.3 Who may vote (`src/queries/vote_query.gd`): `test/unit/queries/test_vote_query.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-VQ-01 | RULE-22 | Living player | New query for a living player | Allowed, weight 1 | Pass |
| UT-VQ-02 | RULE-23 | Dead, last vote unused | Dead player | Allowed | Pass |
| UT-VQ-03 | RULE-23 | Dead, last vote spent | Dead, `has_ghost_vote = false` | Not allowed | Pass |
| UT-VQ-04 | RULE-40 | Departed | Departed, last vote unused | Not allowed | Pass |

### 1.4 Neighbours and pairs (`src/rules/seating.gd`): `test/unit/rules/test_seating.gd`

The Empath counts a player's two living neighbours; the Chef counts pairs of neighbours.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-SEAT-01 | §7 | Wraps around | 5 players; seats 0 and 4 | {1, 4} and {0, 3} | Pass |
| UT-SEAT-02 | §7, RULE-40 | Skips dead and departed | 7 players; seats 3–4 dead, 5 departed; seat 2 | {1, 6} | Pass |
| UT-SEAT-03 | | Two in play | Only seats 0 and 2 in play | Seat 2, listed once | Pass |
| UT-SEAT-04 | | Nobody else | Only seat 0 in play | Empty | Pass |
| UT-SEAT-05 | §7 | Dead player chosen | Seat 2 dead; its neighbours | {1, 3} | Pass |
| UT-SEAT-06 | | Not in the game | A player who isn't in the list | Empty (was O-1) | Pass |
| UT-SEAT-07 | Chef | Pairs wrap and overlap | 4 players | 0–1, 1–2, 2–3, 3–0 | Pass |
| UT-SEAT-08 | Chef | Small circles | 2 players; 1; none | 1 pair (not 2); 0; 0 | Pass |
| UT-SEAT-09 | Chef | Out of play is skipped | 5 players; seat 1 dead, seat 3 left | 0–2, 2–4, 4–0 | Pass |

### 1.5 Night order (`src/rules/night_order.gd`): `test/unit/rules/test_night_order.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-NIGHT-01 | §8 | Night order, not seat order | Seats: Butler, Librarian, Poisoner; first night | Poisoner, Librarian, Butler | Pass |
| UT-NIGHT-02 | ST-06 | Skips who can't wake | Poisoner dead, Librarian departed, Soldier (never wakes), Empath | Only Empath | Pass |
| UT-NIGHT-03 | RULE-08 | Wakes as the shown role | Drunk shown as Librarian, with Chef and Washerwoman | Washerwoman, Drunk, Chef | Pass |
| UT-NIGHT-04 | §8 | First vs other nights | Monk and Librarian | First night: Librarian. Other nights: Monk | Pass |
| UT-NIGHT-05 | §8 | Wakes when dead | Dead Ravenkeeper whose ability wakes them; other night | Wakes | Pass |
| UT-NIGHT-06 | §8 | Roles that affect each other | Empath, Imp, Monk, Poisoner; other night | Poisoner, Monk, Imp, Empath | Pass |
| UT-NIGHT-07 | Imp | New Imp | Two Imps, the first dead | Only the living one | Pass |

### 1.6 Team counts (`constants/distribution.gd`): `test/unit/constants/test_distribution.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-DIST-01 | RULE-03 | Rows add up | Every row | One row each for 5–15; each sums to its player count | Pass |
| UT-DIST-02 | RULE-06 | One Demon | Every row | Demon count is 1 | Pass |
| UT-DIST-03 | RULE-03 | Matches the rules table | Every row vs rules.md | Equal | Pass |

### 1.7 Baron (`BaronAbility`): `test/unit/abilities/test_baron.gd`

BotC Baron: two extra Outsiders at setup, each replacing a Townsfolk. Nothing deals roles yet.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| UT-BARON-01 | RULE-07 | Asked at setup | Ask the Baron without an owner; ask the Imp | 2; 0 | Pass |
| UT-BARON-02 | RULE-07 | Enough Townsfolk | Take 2 Townsfolk from every row of the table | At least 1 left | Pass |

### 1.8 Room service (`server/room-service/room.js`): `server/room-service/test/`

Run with Node's own test runner, not GUT: `npm test` in `server/room-service`.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| UT-ROOM-01 | NET-02 | Make 1,000 codes | 6 characters, no `0 O 1 I L` | Pass |
| UT-ROOM-02 | NET-02 | The new code is already in use | Another is made | Pass |
| UT-ROOM-03 | NET-01 | Join with lowercase letters and spaces | Joins | Pass |
| UT-ROOM-04 | NET-01 | Unknown or closed code | "Room not found" | Pass |
| UT-ROOM-05 | NET-09 | 27th person | "Room is full" | Pass |
| UT-ROOM-06 | NET-10 | Different version | Refused with the reason | Pass |
| UT-ROOM-07 | NET-08 | Host presses Leave | Next in join order is host at once, same code | Pass |
| UT-ROOM-08 | NET-08 | Host drops, back within 45 s | Still host | Pass |
| UT-ROOM-09 | NET-08 | Host drops for longer | Next in join order is host; the old host returns as an ordinary member | Pass |
| UT-ROOM-10 | NET-08 | The next person has dropped too | Skipped | Pass |
| UT-ROOM-11 | NET-08 | Two hosts leave one after the other | The third person is host | Pass |
| UT-ROOM-12 | NET-08 | Someone leaves and joins again | They go to the back of the order | Pass |
| UT-ROOM-13 | NET-11 | Return with the right identity, and a wrong one | Same person and place in line; a new person | Pass |
| UT-ROOM-14 | NET-11 | Return while the old connection still looks open | The new one replaces it, one person | Pass |
| UT-ROOM-15 | NET-07 | An introduction to someone in another room, or claiming another sender | Not delivered; the real sender is used | Pass |
| UT-ROOM-16 | NET-15 | Everyone gone for a minute, and someone back just before | Closed; stays open | Pass |
| UT-ROOM-17 | NET-08 | The host's computer loses power, so their connection still looks open | A new host 45 s after they were last heard | Pass |
| UT-ROOM-18 | NET-08 | The host restarts their game, with others there and alone | The next person hosts; alone, they host again | Pass |
| UT-ROOM-19 | NET-14 | The service was down, and the host is the last to be back | Still host, and the game goes on | Pass |
| UT-ROOM-20 | NET-07 | Broken, empty and huge messages | Ignored | Pass |
| UT-ROOM-21 | NET-08 | The host is gone, and everyone else reconnects at the same moment, again and again | A new host after 45 s; the wait doesn't start over | Pass |
| UT-ROOM-22 | NET-08 | The host was silent for too long, but their game still runs | Their connection is closed, so they return: as the host in time, otherwise as an ordinary member | Pass |
| UT-ROOM-23 | NET-08 | The host leaves while the next person has been silent for 30 seconds | The next person who is really there hosts | Not run |
| UT-ROOM-24 | NET-09 | One address tries to fill the room | Refused before every place is taken; friends in one home still fit | Not run |
| UT-ROOM-25 | NET-15 | Connections that never say hello, also when there is no room | Refused or closed after a few seconds, and closed along with the room | Not run |
| UT-ROOM-26 | NET-15 | Everyone's computer loses power, so their connections still look open | The room closes | Not run |
| UT-ROOM-27 | NET-08, NET-10 | Someone is refused while the host has been silent for too long | The wait for a new host still starts | Not run |
| UT-ROOM-28 | NET-01 | An address that can't be read, such as `/join/%` | "Room not found", no error | Not run |
| UT-ROOM-29 | NET-07 | An introduction without data | Not passed on, and no error in the host's game | Not run |
| UT-ROOM-30 | NET-09 | The host drops from a full room, someone joins, the host returns | Never more than 26 people | Not run |
| UT-ROOM-31 | NET-08, NET-15 | With the relay: someone quits while joining, or says hello twice | Nobody stays behind who isn't there | Not run |
| UT-ROOM-32 | NET-08 | With the relay: it doesn't answer | People can still join and leave, and a new host is chosen | Not run |
| UT-ROOM-33 | NET-11 | A second copy connects, then the older copy tries again by itself | The second copy stays, and the older one is told why | Not run |

---

## 2. Integration tests (`test/integration`)

Each test starts a game with `GameManager.setup` and calls `GameManager.reset()` afterwards.

### 2.1 Kills (`GameManager.kill`): `test/integration/test_kill.gd`

Seat 0 is the Demon, seat 1 the target.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-KILL-01 | §7 Imp | Demon attack | Demon kill on seat 1 | Dead; `player_died(p1, DEMON)` once | Pass |
| IT-KILL-02 | §7 Monk | Protected | Seat 1 PROTECTED; Demon kill | Alive; no `player_died` | Pass |
| IT-KILL-03 | RULE-26 | Protection vs execution | Seat 1 PROTECTED; execution | Dead | Pass |
| IT-KILL-04 | §7 Soldier | Attack prevented | Seat 1 has a preventing ability; Demon kill | Alive; no `player_died` | Pass |
| IT-KILL-05 | RULE-61 | Poisoned prevention fails | Same, seat 1 poisoned | Dead | Pass |
| IT-KILL-06 | | Not in play | Kill seat 1 twice; kill departed seat 2 | One `player_died`; seat 2 untouched | Pass |

### 2.2 What information sees (`Reveal`, `ApparentRoleQuery`): `test/integration/test_reveals.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-REVEAL-01 | RULE-08 | Real role, not shown role | Outsider shown as a Townsfolk role | Role/Team reveals and `Reveal.of` use the real role | Pass |
| IT-REVEAL-02 | RULE-50 | Registers as another role | Minion with a register-as-Townsfolk ability (as the Spy) | Matches that role, Townsfolk and good; `Reveal.of` gives it | Pass |
| IT-REVEAL-03 | RULE-61 | Poisoned register-as fails | Same Minion, poisoned | Registers as the real role and evil | Pass |

### 2.3 Telling information (`GameManager.tell`, `CountForm`): `test/integration/test_tell.gd`

Evil count among seats 1–3 (true count 1).

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-TELL-01 | Poisoned | Healthy gets the truth | Tell a healthy player; the Storyteller would answer 3 | Storyteller not asked; count 1 emitted once | Pass |
| IT-TELL-02 | Poisoned | Poisoned gets the Storyteller's pick | Poisoned; the Storyteller answers 3 | Form starts true; filled once, `choose()` never called; told 3 | Pass |
| IT-TELL-03 | Poisoned | False counts in range | Poisoned; try −1 to 4 | Only 0–3 are valid | Pass |
| IT-TELL-04 | | Invalid pick | Poisoned; the Storyteller answers 7 | Error logged; told the true 1 | Pass |
| IT-TELL-05 | | No possible answer | Healthy, nothing on offer | Not asked; nothing emitted | Pass |

### 2.4 Who wakes (`GameManager.can_act`): `test/integration/test_can_act.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ACT-01 | RULE-61 | Poisoned info still acts | Poison an info ability and a plain one | `can_act` true / false; `is_working` false for both | Pass |
| IT-ACT-02 | §8 | Dead players | Dead plain; dead wakes-when-dead; departed wakes-when-dead; dead works-when-dead | false / true / false / false | Pass |

### 2.5 Ability copies (`GameManager.add_player`, `Ability.listen`): `test/integration/test_ability_lifecycle.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ABIL-01 | | One copy per player | Two players share one RoleDef | Separate copies, not the RoleDef's; `me` is each owner | Pass |
| IT-ABIL-02 | | No leaks between games | A listening ability hears a death; reset; new game, another death | The old copy hears nothing more | Pass |
| IT-ABIL-03 | | Old players are forgotten | A game with a Drunk, a poisoned player, an execution and a new Imp, then a reset, as every replay does | No player or ability of it is kept in memory | Pass |

### 2.6 Librarian (`LibrarianAbility`, `OneOfForm`): `test/integration/test_librarian.gd`

BotC Librarian: "one of these two players is a particular Outsider, or none are in play"
(rules.md §7).

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-LIB-01 | | Outsider plus a decoy | Librarian, Washerwoman, Butler, Imp | OneOfInfo: reveal Butler, 2 shown including the Butler, Librarian not shown | Pass |
| IT-LIB-02 | NET-07 | View hides the answer | View of that info | Keys are only kind, receiver, reveal kind and id, and `among` (seat order) | Pass |
| IT-LIB-03 | | No Outsiders | Librarian, Washerwoman, Imp | CountInfo of Outsiders, 0 | Pass |
| IT-LIB-04 | RULE-08 | Real role | Drunk shown as Chef | Drunk is shown; reveal is Drunk | Pass |
| IT-LIB-05 | Glossary "Register as" | Registers as an Outsider | Spy registering as Butler; no real Outsiders | Spy is shown; reveal is Butler | Pass |
| IT-LIB-06 | Poisoned | Poisoned Librarian | Poisoned; Storyteller picks Saint | Offered every script **Outsider** and nothing else; told Saint | Pass |
| IT-LIB-07 | Poisoned | Poisoned, told zero | Poisoned; Butler in play; Storyteller picks "none" | CountInfo, 0 | Pass |
| IT-LIB-09 | | No room for a decoy | Librarian and Butler only | Only the Butler shown | Pass |

### 2.7 One Storyteller decision (`OneOfForm`): `test/integration/test_one_of_form.gd`

Washerwoman (the receiver), Chef, Empath, Poisoner, Imp. The Butler is on the script, not in play.
The roles offered come from the Washerwoman's ability.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-FORM-01 | | Healthy: one decision | Storyteller picks Empath, seats 2 and 4 | Asked once; told exactly that | Pass |
| IT-FORM-02 | Poisoned | Poisoned: one decision | Poisoned; picks Chef, shows the Poisoner and Imp | Filled once, `choose()` never called; told exactly that | Pass |
| IT-FORM-03 | | Nothing to choose | No Outsiders in play (with "none"); one Minion with everyone shown | Not asked; the first is told as a count of 0 | Pass |
| IT-FORM-04 | | No lies when healthy | Picks Chef without showing the Chef | Error logged; a true answer is told instead | Pass |
| IT-FORM-05 | | Own role, poisoned | Poisoned Washerwoman | Washerwoman isn't offered and isn't valid | Pass |
| IT-FORM-06 | Spy, Recluse | Exactly one match | Poisoner registers as the Chef | Showing the Chef and Poisoner is invalid; the Poisoner and Empath is valid | Pass |
| IT-FORM-07 | Poisoned | Truth available when poisoned | Read and change a poisoned form | Starts true; `matches` shows the truth; `is_true` tells them apart | Pass |
| IT-FORM-08 | | Wrong players | Too few, too many, a repeat, the receiver | Not valid | Pass |
| IT-FORM-09 | | Scales | 3 players shown | Told 3 players, in seat order | Pass |
| IT-FORM-10 | Librarian, Investigator | When "none" is allowed | Minion form: healthy; without `none_of`; poisoned | Invalid; invalid; valid | Pass |
| IT-FORM-11 | Poisoned | False role when none are in play | Poisoned, no Outsiders; pick Butler | Valid; told as a OneOfInfo | Pass |

### 2.8 Washerwoman and Investigator: `test/integration/test_one_of_roles.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ROLE-01 | | Washerwoman | One other Townsfolk in play | Told that Townsfolk role, with them shown | Pass |
| IT-ROLE-02 | | Investigator | One Minion in play | Told that Minion role, with them shown | Pass |
| IT-ROLE-03 | Glossary "Register as" | No visible Minion | The only Minion is a Spy registering as Butler | CountInfo of Minions, 0 | Pass |
| IT-ROLE-04 | | The only Townsfolk | 5 players with the Baron; the Washerwoman is the only Townsfolk | CountInfo of Townsfolk, 0; the Storyteller confirms it | Pass |

### 2.9 Empath (`EmpathAbility`, `CountForm`): `test/integration/test_empath.gd`

BotC Empath: how many of their two living neighbours are evil. The Empath is seat 0.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-EMP-01 | | Wraps around | Imp in seat 1, Poisoner in the last seat | Counts seats 1 and 4: 2 | Pass |
| IT-EMP-02 | | Skips dead and departed | Dead Poisoner on one side, departed Butler then Imp on the other | Counts the Chef and Imp: 1 | Pass |
| IT-EMP-03 | Spy, Recluse | Registers as | Spy (as Butler) and Recluse (as Imp) as neighbours | 1 | Pass |
| IT-EMP-04 | Poisoned | Poisoned range | Poisoned; try −1 to 5; Storyteller picks 0 | Only 0–2 valid; told 0 | Pass |

### 2.10 Chef (`ChefAbility`, `PairForm`): `test/integration/test_chef.gd`

BotC Chef: how many pairs of evil players sit next to each other. The Chef is seat 0. Counting
pairs is covered by UT-SEAT-07 to UT-SEAT-09.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-CHEF-01 | Spy, Recluse | Registers as | Spy (as Butler) next to the Imp; Recluse (as Imp) next to the Imp | 0; 1 | Pass |
| IT-CHEF-02 | NET-07 | Healthy | One real pair | Not asked; told 1; the view names no players | Pass |
| IT-CHEF-03 | Poisoned | Poisoned range | Poisoned, true count 1; try −1 to 6; Storyteller picks 3 | Only 0–5 valid (players in play); told 3 | Pass |

### 2.11 Single-player info (`IdentityForm`): `test/integration/test_identity_form.gd`

How the BotC Undertaker and Ravenkeeper learn a role. Ravenkeeper (the receiver), Washerwoman,
Butler, Recluse (registers as the Imp), Imp. The Undertaker uses it (§2.14).

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ID-01 | Poisoned | Any team (was IT-LIB-08) | Poisoned; options for the Butler | Butler first and once; Imp and Washerwoman offered | Pass |
| IT-ID-02 | Recluse | Registered role is true | Healthy; ask about the Recluse | Starts on Imp; not asked; "Recluse" is invalid | Pass |
| IT-ID-03 | | Only the subject | Ask about the Butler; pick the Washerwoman as the Washerwoman | Invalid | Pass |
| IT-ID-04 | Poisoned | Own role is never a lie | Poisoned Ravenkeeper; then shown as the Washerwoman (as a Drunk would be) | "Ravenkeeper" invalid; then Washerwoman not offered, Ravenkeeper is | Pass |

### 2.12 Fortune Teller (`FortuneTellerAbility`, `YesNoForm`): `test/integration/test_fortune_teller.gd`

BotC Fortune Teller: picks 2 players and learns if either is a Demon. One good player, the red
herring, registers as a Demon to the Fortune Teller only. The Fortune Teller is seat 0; then
Chef, Washerwoman, Poisoner, Imp unless the case says otherwise.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-FT-01 | | A Minion isn't a Demon | Pick Chef + Poisoner; then Chef + Imp | No; yes | Pass |
| IT-FT-02 | Red herring | Only to the Fortune Teller | Chef is the red herring; pick Chef + Washerwoman; the Washerwoman looks at the Chef | Yes; the Washerwoman sees a good Townsfolk | Pass |
| IT-FT-03 | Red herring | Own red herring | The Fortune Teller is the red herring; picks themselves + Chef | Yes; nobody else sees them as a Demon | Pass |
| IT-FT-04 | Recluse | Registers as | Chef + Recluse (registers as the Imp) | Yes | Pass |
| IT-FT-05 | | Dead and repeated picks | Dead Imp picked twice; Chef picked twice | Yes; no | Pass |
| IT-FT-06 | Poisoned | Either answer | Healthy, then poisoned; Storyteller picks yes for Chef + Washerwoman | Healthy not asked; poisoned asked once, yes and no both valid, told yes | Pass |
| IT-FT-07 | Journal | Names the picks | Pick Washerwoman + Imp | `among` is seats 2 and 4; the view has "yes" | Pass |

### 2.13 Executions (`GameManager.execute`): `test/integration/test_execute.gd`

An execution is the day's execution even if nobody dies; the death itself goes through `kill`.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-EXEC-01 | RULE-26 | Living player | Execute seat 1 | Dead; `player_executed(p1)` and `player_died(p1, EXECUTION)` | Pass |
| IT-EXEC-02 | Undertaker | Dead player | Seat 1 already dead; execute | `player_executed(p1)`; no `player_died` (so the Undertaker learns nothing) | Pass |
| IT-EXEC-03 | RULE-40 | Departed player | Seat 1 departed; execute | Nothing emitted; still alive | Pass |
| IT-EXEC-04 | | Announced first | Record signal order | `executed` before `died` (the death can end the game) | Pass |

### 2.14 Undertaker (`UndertakerAbility`, `IdentityForm`): `test/integration/test_undertaker.gd`

BotC Undertaker: each night, learns which character died by execution today. An execution that
kills nobody teaches nothing. Seats: 0 Undertaker, 1 Chef, 2 Drunk (believes they're the
Washerwoman), 3 Recluse (registers as the Imp), 4 Poisoner, 5 Imp.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-UND-01 | Drunk | Real role | Execute the Drunk; night | Learns Drunk (not Washerwoman); subject is seat 2 | Pass |
| IT-UND-02 | | No death, no info | Seat 1 already dead; execute; night | Nothing told | Pass |
| IT-UND-03 | | Only executions | Demon kills the Chef; night. Then execute the Poisoner, Demon kills the Chef; night | Nothing; then Poisoner | Pass |
| IT-UND-04 | Recluse | Registers even if dead | Execute the Recluse; night | Learns Imp | Pass |
| IT-UND-05 | | Today only | Execute the Chef; night; night again | Chef; then nothing | Pass |
| IT-UND-06 | Poisoned | Only the executed | Poisoned; execute the Chef; Storyteller picks the Imp | Asked once, about the Chef only; told Imp | Pass |
| IT-UND-07 | | Night ends before their turn | Execute the Chef; the Storyteller goes to dawn before they wake; next night | Doesn't wake; nothing told | Pass |

### 2.15 Monk (`MonkAbility`, night statuses): `test/integration/test_monk.gd`

BotC Monk: each night except the first, picks a player other than themselves, who is safe from
the Demon tonight. Also covers when night statuses end. Seats: 0 Monk, 1 Imp, 2 Chef, 3 Poisoner.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-MONK-01 | Poisoned | Doesn't wake | Monk poisoned | `can_act` is false (protecting isn't information) | Pass |
| IT-MONK-02 | RULE-26 | Demon only | Protect the Chef; Imp attacks; dawn; execute the Chef | Survives the Imp; dies to the execution | Pass |
| IT-MONK-03 | | Until dawn | Protect the Chef; dawn; next night the Imp attacks | Dies | Pass |
| IT-MONK-04 | | Who can be picked | Pick themselves, a departed player, a dead player, the Imp | The dead player and the Imp | Pass |
| IT-MONK-05 | | Imp attacks themselves | Protect the Imp; the Imp attacks themselves | Survives | Pass |
| IT-MONK-06 | Poisoner | Poison lasts the day | Poison the Chef; dawn; next night starts | Poisoned during the day; cured when the night starts | Pass |

### 2.16 Ravenkeeper (`RavenkeeperAbility`, `IdentityForm`): `test/integration/test_ravenkeeper.gd`

BotC Ravenkeeper: if they die at night, they wake to choose a player and learn their character.
Seats: 0 Ravenkeeper, 1 Chef, 2 Poisoner, 3 Imp.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-RAVEN-01 | | Night death | Imp kills them at night; pick the Imp | `can_act` true while dead; learns Imp | Pass |
| IT-RAVEN-02 | | Day death | Executed by day | `can_act` false | Pass |
| IT-RAVEN-03 | | Alive | Pick the Imp while alive | Nothing told | Pass |
| IT-RAVEN-04 | | Once | Killed at night; pick; then pick again | `can_act` false after; nothing told the second time | Pass |
| IT-RAVEN-05 | | Any pick | Chef dead; killed at night; pick themselves | Themselves and the dead Chef pickable; learns Ravenkeeper | Pass |
| IT-RAVEN-06 | Poisoned | Still wakes | Poisoned, killed at night; Storyteller says the Imp is the Chef | `can_act` true; told Chef | Pass |
| IT-RAVEN-07 | | Skipped | Killed at night; skipped; next night | Doesn't wake | Pass |

### 2.17 Virgin (`VirginAbility`): `test/integration/test_virgin.gd`

BotC Virgin: the first time they're nominated, a Townsfolk nominator is executed immediately.
Seats: 0 Virgin, 1 Chef, 2 Washerwoman, 3 Butler, 4 Poisoner, 5 Imp, 6 Drunk (believes they're
the Chef), 7 Spy (registers as the Chef), 8 Undertaker. Nominations are sent as
`EventBus.player_nominated`.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-VIRGIN-01 | | Townsfolk nominator | Chef nominates | Chef dead; `player_executed` and `player_died(EXECUTION)` | Pass |
| IT-VIRGIN-02 | | First nomination only | Poisoner nominates; then Chef | Nobody executed | Pass |
| IT-VIRGIN-03 | Poisoned | Wasted | Poisoned; Chef nominates; cured; Washerwoman nominates | Nobody executed | Pass |
| IT-VIRGIN-04 | | Dead Virgin | Dead; Chef nominates | Chef alive | Pass |
| IT-VIRGIN-05 | Drunk | Real Outsider | Drunk nominates | Drunk alive | Pass |
| IT-VIRGIN-06 | Spy | Registers as Townsfolk | Spy nominates | Spy executed | Pass |
| IT-VIRGIN-07 | | Self-nomination | Virgin nominates themselves | Virgin executed | Pass |
| IT-VIRGIN-08 | | Other nominations | Chef nominates the Butler; Washerwoman nominates the Virgin | Washerwoman executed | Pass |
| IT-VIRGIN-09 | Undertaker | Counts as the execution | Chef nominates; Undertaker acts | Undertaker learns Chef | Pass |

### 2.18 Slayer (`SlayerAbility`): `test/integration/test_slayer.gd`

BotC Slayer: once per game, by day, choose a player; if they're the Demon, they die. Seats:
0 Slayer, 1 Chef, 2 Poisoner, 3 Imp, 4 Recluse (registers as the Imp).

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-SLAYER-01 | | Hits the Demon | Shoot the Imp | Dead; `player_died(p3, SLAYER)` | Pass |
| IT-SLAYER-02 | | Once per game | Shoot the Chef; then the Imp | Imp alive | Pass |
| IT-SLAYER-03 | Poisoned | Wasted | Poisoned; shoot the Imp; cured; shoot again | Imp alive both times | Pass |
| IT-SLAYER-04 | | Day only | Shoot at night; then by day | Alive; then dead | Pass |
| IT-SLAYER-05 | Recluse | Registers as | Shoot the Recluse | Dead | Pass |
| IT-SLAYER-06 | | Minion | Shoot the Poisoner | Alive; no `player_died` | Pass |
| IT-SLAYER-07 | Monk | Not stopped | Imp PROTECTED; shoot | Dead | Pass |

### 2.19 Soldier (`SoldierAbility`): `test/integration/test_soldier.gd`

BotC Soldier: safe from the Demon. Seats: 0 Soldier, 1 Imp, 2 Chef.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-SOLDIER-01 | | Safe | Imp attacks the Soldier | Alive | Pass |
| IT-SOLDIER-02 | | Only the Soldier | Imp attacks the Chef | Dead | Pass |
| IT-SOLDIER-03 | Poisoned | Not safe | Poisoned; Imp attacks | Dead | Pass |
| IT-SOLDIER-04 | | Execution | Execute the Soldier | Dead | Pass |
| IT-SOLDIER-05 | | Other queries | Ask if the Chef and the Imp look like the Demon to the Soldier | No error; no, yes | Pass |

### 2.20 Mayor (`MayorAbility`): `test/integration/test_mayor.gd`

BotC Mayor: if only 3 players live and no execution occurs, good wins; if the Mayor would die at
night, the Storyteller may kill another player instead. The win tests pass a `DayEndContext` to
`GameManager.check_win` themselves, except IT-MAYOR-03, which ends a real `Day`.
Seats: 0 Mayor, 1 Imp, 2 Chef, 3 Soldier, 4 Washerwoman, 5 a test ability that can stop attacks on
one seat (like a Tea Lady).

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-MAYOR-01 | | Wins | 3 alive (Mayor among them); check before the day ends; day ends with no execution | No winner; `game_over(GOOD)` | Pass |
| IT-MAYOR-02 | | Execution stops it | 3 alive; the day ends after an execution | No winner | Pass |
| IT-MAYOR-03 | | Dead player executed | 3 alive; a dead player is executed, then the day ends | No winner (it's still an execution) | Pass |
| IT-MAYOR-04 | | Four alive | 4 alive; day ends with no execution | No winner | Pass |
| IT-MAYOR-05 | Poisoned | No win | Poisoned Mayor; 3 alive; no execution | No winner | Pass |
| IT-MAYOR-06 | | Redirect | One player left; Imp attacks the Mayor; Storyteller picks the Chef | Asked once; Mayor first, the one who left not offered; Chef dies (`DEMON`); Mayor alive | Pass |
| IT-MAYOR-07 | Soldier, Monk | Redirect onto the safe | Redirect to the Soldier; then to a PROTECTED Chef | Nobody dies | Pass |
| IT-MAYOR-08 | | Default Storyteller | Imp attacks the Mayor; first option | Mayor dies | Pass |
| IT-MAYOR-09 | Poisoned | No redirect | Poisoned Mayor attacked; Storyteller would pick the Chef | Mayor dies; not asked | Pass |
| IT-MAYOR-10 | | Prevented first | Another ability stops attacks on the Mayor; Storyteller would pick the Chef | Both alive | Pass |
| IT-MAYOR-11 | | Dead Mayor | 3 alive, but not the Mayor; day ends with no execution | No winner | Pass |
| IT-MAYOR-12 | Drunk | Believes they're the Mayor | Drunk, Imp and Chef alive; day ends with no execution | No winner | Pass |
| IT-MAYOR-13 | | Redirect onto a dead player | Washerwoman dead; Imp attacks the Mayor; Storyteller picks the Washerwoman | Offered; nobody dies | Pass |

### 2.21 Saint (`SaintAbility`, `WinCheck`): `test/integration/test_saint.gd`

BotC Saint: if you die by execution, your team loses. Seats: 0 Saint, 1 Chef, 2 Slayer, 3 Poisoner,
4 Imp.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-SAINT-01 | | Executed | Execute the Saint | Evil wins; `game_over` sent once | Pass |
| IT-SAINT-02 | Poisoned | No loss | Poisoned; execute the Saint | Dead; no winner | Pass |
| IT-SAINT-03 | | Other deaths | Killed by the Demon; by the Slayer | No winner | Pass |
| IT-SAINT-04 | | Already dead | Demon kills the Saint; execute them | No winner | Pass |
| IT-SAINT-05 | | Someone else | Execute the Chef; then the Slayer while the Saint is dead | No winner | Pass |

### 2.22 Butler (`ButlerAbility`): `test/integration/test_butler.gd`

BotC Butler: picks a Master each night and may only vote if they do. The game marks the Master but
doesn't stop the vote. Seats: 0 Butler, 1 Chef, 2 Empath, 3 Imp.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-BUTLER-01 |  | One Master at a time | Pick the Chef; dawn; next night pick the Empath | Chef all day; then only the Empath | Pass |
| IT-BUTLER-02 |  | Who can be picked | A dead player, themselves, someone who left | Only the dead player | Pass |
| IT-BUTLER-03 |  | Not enforced | Vote while the Master doesn't | The vote counts | Pass |
| IT-BUTLER-04 | Red herring | Night starts | Chef is Master and red herring; next night | No Master; still the red herring | Pass |

### 2.23 Drunk (`DrunkAbility`): `test/integration/test_drunk.gd`

BotC Drunk: thinks they're a Townsfolk. Seats: 0 Drunk, 1 Chef, 2 Imp, 3 Librarian.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-DRUNK-01 |  | Believed role's picks | Believes Monk | Picks 1, not themselves | Pass |
| IT-DRUNK-02 | Monk | Wakes, no effect | Protects the Chef; Imp attacks | Can act; Chef dies | Pass |
| IT-DRUNK-03 | Empath | Own neighbours | Acts as the Empath | Told about seats 1 and 3 | Pass |
| IT-DRUNK-04 | Fortune Teller | Lied to while healthy | Storyteller gives a false answer | Told the lie | Pass |
| IT-DRUNK-05 | Undertaker | Hears executions | Execute someone; act | Learns a role | Pass |
| IT-DRUNK-06 | Ravenkeeper | Killed at night | Imp kills them | Wakes | Pass |
| IT-DRUNK-07 | Slayer | Shoots the Imp | Act by day | Imp alive | Pass |
| IT-DRUNK-08 | Soldier | Attacked | Imp attacks | Dead | Pass |
| IT-DRUNK-09 | Virgin | Nominated by a Townsfolk | Chef nominates them | Chef alive | Pass |
| IT-DRUNK-10 |  | No leaks | The game resets | The believed ability hears nothing more | Pass |
| IT-DRUNK-11 | RULE-08 | Picks themself | Thinks they're the Ravenkeeper; killed at night; picks themself | Learns Ravenkeeper; "Drunk" can't be chosen | Pass |

### 2.24 Recluse (`RecluseAbility`): `test/integration/test_recluse.gd`

BotC Recluse: might register as evil, and as a Minion or Demon, even if dead. Seats: 0 Undertaker,
1 Recluse, 2 Poisoner, 3 Imp, 4 Slayer.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-RECLUSE-01 |  | Options | Look at the Recluse | Offered themselves first, then only evil roles | Pass |
| IT-RECLUSE-02 | Undertaker | Even if dead | Registers as the Imp; executed | Undertaker learns Imp | Pass |
| IT-RECLUSE-03 | Poisoned | No ability | Poisoned | Looks like the Recluse | Pass |
| IT-RECLUSE-04 | Slayer | Shot as the Imp | Slayer shoots them | Dead; no winner | Pass |
| IT-RECLUSE-05 |  | Not a real Demon | Registers as the Imp; execute the Imp | Good wins | Pass |
| IT-RECLUSE-06 |  | Only themselves | Look at the Slayer | Slayer | Pass |
| IT-RECLUSE-07 |  | No evil roles on the script | Look at the Recluse | Recluse | Pass |

### 2.25 Spy (`SpyAbility`, `GrimoireForm`): `test/integration/test_spy.gd`

BotC Spy: sees the Grimoire each night, and might register as good, even if dead. Seats: 0 Spy,
1 Chef, 2 Drunk (believes Empath), 3 Recluse, 4 Imp, 5 Undertaker, 6 Butler.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-SPY-01 | Recluse, Drunk | Real roles | Spy acts | Recluse and Drunk as they are, with what the Drunk believes | Pass |
| IT-SPY-02 |  | Reminders | Old poison, red herring, Master, dead Imp | All but the old poison | Pass |
| IT-SPY-03 |  | Snapshot | Change the game after it's shown | The Grimoire doesn't change | Pass |
| IT-SPY-04 |  | No lies when healthy | Show the Imp as the Chef | Invalid | Pass |
| IT-SPY-05 | Poisoned | Lied to | Same, poisoned | Told the lie; their own page hides the poison | Pass |
| IT-SPY-06 | Poisoned | Believable lies | Change their own role; use a role not on the script | Both invalid | Pass |
| IT-SPY-07 |  | Options | Look at the Spy | Offered themselves first, then only good roles | Pass |
| IT-SPY-08 | Undertaker | Dead Spy | Execute the Spy; the Undertaker acts | Spy can't act; Undertaker learns Chef | Pass |
| IT-SPY-09 | Poisoned | No ability | Poisoned | Looks like the Spy | Pass |
| IT-SPY-10 | NET-07 | View | Read the view | Only ids and values | Pass |

### 2.26 Imp (`ImpAbility`): `test/integration/test_imp.gd`

BotC Imp: kills each night; if they kill themselves, a Minion becomes the Imp. Seats: 0 Imp,
1 Mayor, 2 Chef, 3 Soldier, 4 Poisoner, 5 Spy, 6 Empath.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-IMP-01 | Mayor | Redirect | Attack the Mayor; Storyteller picks the Chef | Asked once; only the Chef dies | Pass |
| IT-IMP-02 | Mayor, Soldier | Redirect onto the Soldier | Same, picks the Soldier | Nobody dies | Pass |
| IT-IMP-03 |  | Dead target | Attack a dead player | Allowed; nobody dies | Pass |
| IT-IMP-04 |  | Passes the role | Kill themselves; Storyteller picks the Spy | Offered only Minions; Spy is the Imp and can kill | Pass |
| IT-IMP-05 |  | Dead Minion | Poisoner dead; kill themselves | Spy becomes the Imp | Pass |
| IT-IMP-06 |  | No Minion left | Both Minions dead; kill themselves | Good wins | Pass |
| IT-IMP-07 |  | Executed | Execute the Imp | Good wins | Pass |
| IT-IMP-08 | Monk | Protected | Protected; kill themselves | Alive; no new Imp | Pass |
| IT-IMP-09 | Spy | Old ability ends | Spy becomes the Imp | Looks like the Imp | Pass |
| IT-IMP-10 | Mayor | Redirect onto the Imp | Attack the Mayor; Storyteller picks the Imp, then the Poisoner | Poisoner becomes the Imp; no winner | Pass |

### 2.27 Scarlet Woman (`ScarletWomanAbility`): `test/integration/test_scarlet_woman.gd`

BotC Scarlet Woman: becomes the Demon if they die with 5 or more alive. Seats: 0 Imp, 1 Poisoner,
2 Scarlet Woman, then Townsfolk.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-SCARLET-01 |  | Takes over | 5 alive; execute the Imp; then the same by the Slayer | One living Imp, the Scarlet Woman | Pass |
| IT-SCARLET-02 |  | Four alive | Execute the Imp | Good wins | Pass |
| IT-SCARLET-03 | RULE-40 | Living only | 6 seats, 1 dead, 1 left | Good wins | Pass |
| IT-SCARLET-04 | Poisoned | Dead or poisoned | Execute the Imp | Good wins both times | Pass |
| IT-SCARLET-05 | Poisoned | Poisoned Imp | Execute the Imp | Still takes over | Pass |
| IT-SCARLET-06 | Imp | Before other Minions | Imp kills themselves, in both seat orders | Scarlet Woman, whoever is picked | Pass |
| IT-SCARLET-07 | Imp | When they don't take over | 4 alive; then 5 alive and poisoned | The Storyteller picks a Minion | Pass |
| IT-SCARLET-08 |  | Dies as the Imp | Execute both | Good wins | Pass |
| IT-SCARLET-09 | RULE-40 | The Imp leaves at night | The Imp leaves on the first night, before their turn, while awake, after attacking, or by day | The Scarlet Woman wakes as the Imp once that night, only if the Imp's turn is still to come; always the next night | Pass |

### 2.28 Poisoner (`PoisonerAbility`): `test/integration/test_poisoner.gd`

BotC Poisoner: poisons a player tonight and tomorrow. Seats: 0 Poisoner, 1 Saint, 2 Ravenkeeper,
3 Soldier, 4 Chef, 5 Imp.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-POISONER-01 |  | Moves each night | Soldier; next night the Chef | Only the Chef | Pass |
| IT-POISONER-02 |  | Who can be picked | Themselves, a dead player, someone who left | The first two | Pass |
| IT-POISONER-03 | Soldier | No ability | Poison the Soldier; Imp attacks | Dead | Pass |
| IT-POISONER-04 |  | Poisoner dies | Poison the Soldier; Imp kills the Poisoner, then attacks the Soldier | Cured; survives | Pass |
| IT-POISONER-05 | Ravenkeeper, Saint | Target dies | Poisoned Ravenkeeper killed; poisoned Saint executed | Still poisoned; no winner | Pass |
| IT-POISONER-06 | Imp | Becomes the Imp | Imp kills themselves | Cured | Pass |

### 2.29 Registering differently each time: `test/integration/test_registering.gd`

The real Recluse and Spy. The Storyteller answers each time someone looks at them.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-REG-01 | Spy | Two answers in one night | Next to the Imp and the Empath; evil to the Chef, then good to the Empath | 1; 0 | Pass |
| IT-REG-02 | Recluse | Two nights | Evil to the Empath, then not | 1; 0 | Pass |
| IT-REG-03 | Washerwoman | Two evil players | Spy as the Ravenkeeper, shown with the Scarlet Woman | Told Ravenkeeper, seats 1 and 2 | Pass |
| IT-REG-04 | Librarian | Recluse as a Minion | No other Outsiders | Told 0 | Pass |
| IT-REG-05 | Investigator | Recluse and Imp | Recluse as the Poisoner; the real Minion is the Baron | Told Poisoner, seats 1 and 2 | Pass |
| IT-REG-06 | Virgin, Undertaker | Executed Spy | Nominates the Virgin as the Chef; the Undertaker looks | Dies; learned as the Drunk | Pass |
| IT-REG-07 | Virgin, Poisoned | Poisoned Spy | Same, poisoned | Alive | Pass |
| IT-REG-08 | Slayer, Poisoned | Poisoned Recluse | Slayer shoots them | Alive | Pass |
| IT-REG-09 | Ravenkeeper, Mayor | Dead Recluse | Imp attacks the Mayor, the Ravenkeeper dies instead and picks the Recluse | Wakes; learns Scarlet Woman | Pass |
| IT-REG-10 | Fortune Teller | Recluse as the red herring | Recluse before, then after the Fortune Teller | Yes both times | Pass |
| IT-REG-11 | Chef | One pair of two | Recluse between the Imp and Poisoner; evil to one, good to the other | 1 | Pass |

### 2.30 Roles together: `test/integration/test_role_combos.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-COMBO-01 | Fortune Teller | New Imp | Pick the Scarlet Woman; execute the Imp; pick them again; then the dead Imp | No; yes; yes | Pass |
| IT-COMBO-02 | Undertaker | Executed Imp, game goes on | Scarlet Woman takes over | No winner; learns Imp | Pass |
| IT-COMBO-03 | Slayer | Red herring | Shoot the red herring | Alive | Pass |
| IT-COMBO-04 | Empath | After the attack | One neighbour executed, the other killed that night | Reads the next living two: 1 | Pass |
| IT-COMBO-05 | Empath | Last three | Empath, Imp and Baron, in every seating | 2 | Pass |
| IT-COMBO-06 | Mayor, Monk | Protected Mayor | Imp attacks; Storyteller would pick the Chef | Nobody dies | Pass |
| IT-COMBO-07 | Mayor | Redirect, then win | 4 alive; the Ravenkeeper dies instead; the day ends with no execution | No winner at night; then good wins | Pass |
| IT-COMBO-08 | Mayor | Executed | Execute the Mayor; Storyteller would pick the Chef | Mayor dies | Pass |
| IT-COMBO-09 | Drunk, Mayor | No redirect | Drunk who believes Mayor is attacked | Drunk dies | Pass |
| IT-COMBO-10 | Drunk, Undertaker | Wrong character | Fortune Teller executed | Can be told Drunk | Pass |
| IT-COMBO-11 | Poisoner, Saint | Cured before the execution | Poison the Saint; the Poisoner becomes the Imp; execute the Saint | Evil wins | Pass |
| IT-COMBO-12 | Virgin, Poisoned | Poisoned nominator | Poisoned Chef nominates | Chef dies | Pass |
| IT-COMBO-13 | Virgin, RULE-31 | Down to two | 3 alive; the Chef nominates | Evil wins | Pass |
| IT-COMBO-14 | Imp, RULE-31 | Down to two | 3 alive; the Imp kills themselves | New Imp; evil wins | Pass |
| IT-COMBO-15 | Imp | Passed on twice | To the Scarlet Woman, then the Baron; execute the Baron | No winner; then good wins | Pass |
| IT-COMBO-16 | Slayer | Dead Slayer | Shoot the Imp | Alive | Pass |
| IT-COMBO-17 | Slayer | Dead Imp | Shoot the dead Imp; then the new one | Nothing; the shot is spent | Pass |
| IT-COMBO-18 |  | First win stands | Execute the Saint; then kill the Imp | Evil; `game_over` sent once | Pass |

### 2.31 Raising hands and counting: `test/integration/test_votes.gd`, `test_nominations.gd`

Seats: 0 Butler, 1 Chef (dead), 2 Empath, 3 Imp.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-VOTES-01 | RULE-23 | Last vote is spent | Dead Chef and Empath vote in two rounds | 2; then 1 | Pass |
| IT-VOTES-02 | RULE-23 | Hand lowered in time | Dead Chef raises and lowers | 0; last vote kept | Pass |
| IT-VOTES-03 | RULE-22 | Raised twice | Empath raises twice | 1 | Pass |
| IT-VOTES-04 | RULE-40 | Leaves before the count | Empath raises, then leaves | 0 | Pass |
| IT-VOTES-05 | Butler, RULE-23 | Dead Butler | Votes without their Master; then again | 1; then can't | Pass |
| IT-VOTES-06 | RULE-40 | The nominee leaves with the most votes | P5 on the block with 4; P2 leaves during their own vote and gets 5 | P5 is still on the block | Pass |
| IT-VOTES-07 | RULE-40 | The nominee leaves with a tie | The same, but P2 gets 4 | P5 is still on the block | Pass |
| IT-VOTES-08 | RULE-23, RULE-40 | A dead voter | A dead player's hand is up when the nominee leaves | They keep their last vote | Pass |
| IT-VOTES-09 | RULE-40 | The next nomination | After IT-VOTES-06, someone else is nominated | They still have to beat 4; the nominator has used their nomination | Pass |

### 2.32 Running a night: `test/integration/test_night.gd`

The Storyteller steps through a `Night`, waking one player at a time. Seats: 0 Monk, 1 Empath,
2 Poisoner, 3 Imp, 4 Chef, 5 Fortune Teller, 6 Ravenkeeper.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-NIGHT-01 | Spy | Dead Spy | Spy dead; other night | Doesn't wake | Pass |
| IT-NIGHT-02 | Poisoned | Wakes without effect | Poisoned Monk picks; Imp attacks | Picks; the player dies | Pass |
| IT-NIGHT-03 | Poisoned | Poisoned Imp | Imp picks a player | Nobody dies | Pass |
| IT-NIGHT-04 |  | First night | Imp and Monk in play | Neither wakes | Pass |
| IT-NIGHT-05 | Empath | Killed tonight | Imp kills the Empath | Empath learns nothing | Pass |
| IT-NIGHT-06 | Imp | New Imp | Imp kills themselves | The new Imp doesn't attack tonight | Pass |
| IT-NIGHT-07 | Fortune Teller, Monk | Illegal picks | Too few, a repeat, themselves | Refused | Pass |
| IT-NIGHT-08 |  | Evil info | First night | Imp learns the Minions and 3 good roles not in play | Pass |
| IT-NIGHT-09 | RULE-15 | Small game | First night with 6 players | Evil learns nothing | Pass |
| IT-NIGHT-10 | Ravenkeeper | Killed tonight | Imp kills the Ravenkeeper | Wakes and learns a role; other nights they stay asleep | Pass |
| IT-NIGHT-11 | Imp | New Imp is told | The Imp dies; a poisoned Minion takes over | Told the truth; the Storyteller isn't asked | Pass |
| IT-NIGHT-12 | RULE-31 | Game ends at night | The Imp leaves 2 alive | Nobody else wakes | Pass |
| IT-NIGHT-13 | RULE-10 | Illegal bluffs | A repeat; in play; evil | Refused | Pass |
| IT-NIGHT-14 | Undertaker | Nothing to learn | No execution; then one | Asleep; wakes | Pass |

### 2.33 Nominations and executions: `test/integration/test_nominations.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-DAY-01 | RULE-20, Virgin | Dead nominator | Dead Townsfolk nominates the Virgin | Doesn't count; ability kept | Pass |
| IT-DAY-02 | RULE-20 | Dead nominee | Nominate and execute a dead player | It's today's execution; nobody dies | Pass |
| IT-DAY-03 | RULE-21 | Once a day | Nominate twice; be nominated twice; next day | Refused; allowed the next day | Pass |
| IT-DAY-04 | RULE-25 | Tie | 3 votes, then 3 votes | Nobody on the block | Pass |
| IT-DAY-05 | RULE-24 | Beat the tie | Then 3 votes; or 4 | Still nobody; on the block | Pass |
| IT-DAY-06 | Virgin | One execution a day | Someone is on the block; the Virgin's ability executes a nominator | Nominations end; the block isn't executed | Pass |
| IT-DAY-07 | RULE-23 | Last vote | A dead player votes; the next day | Can't vote | Pass |
| IT-DAY-08 | Mayor | Tied vote | 3 alive; the vote ties; the day ends | Good wins | Pass |
| IT-DAY-09 | | Vote still open | End the day during a vote | Nothing happens; nobody is executed | Pass |
| IT-DAY-10 | RULE-11, RULE-26 | Executing the dead | A dead player is executed; nominate again | Refused: it was the day's execution | Pass |

### 2.34 Setup (`Bag`, `GameManager.prepare`): `test/integration/test_setup.gd`, `test_setup_departures.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-SETUP-01 | RULE-07, Baron | Counts | 7 players with the Baron | 3 Townsfolk, 2 Outsiders, 1 Minion, 1 Demon | Pass |
| IT-SETUP-02 | RULE-08, Drunk | Shown role | Deal the Drunk | Shown a Townsfolk not in play | Pass |
| IT-SETUP-03 | Fortune Teller | Red herring | Prepare the first night | A good player, only if there's a Fortune Teller | Pass |
| IT-SETUP-04 | RULE-04 | Duplicates | A role twice in the bag | Refused | Pass |
| IT-SETUP-05 | RULE-01 | Player count | 4 roles; 16 roles | Refused | Pass |
| IT-SETUP-06 | Drunk | Thinks they're the Fortune Teller | Prepare the first night | No red herring | Pass |
| IT-SETUP-07 | RULE-40 | Someone leaves during the setup questions | The Fortune Teller or the Drunk leaves during their question, a later one, or the only one (in `test_setup_departures.gd`) | No more questions about them | Pass |
| IT-SETUP-08 | RULE-09, RULE-40 | A departed red herring | Another good player leaves while the red herring is being chosen | They aren't offered, and are refused | Pass |

### 2.35 Leaving mid-game: `test/integration/test_depart.gd`, `test_setup_departures.gd`

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-DEPART-01 | RULE-40 | Demon leaves | The Imp leaves; no Scarlet Woman | Good wins at once | Pass |
| IT-DEPART-02 | Poisoner | Poison ends | The Poisoner leaves | Their target is healthy | Pass |
| IT-DEPART-03 | RULE-40 | Not a death | A player leaves | Undertaker, Ravenkeeper and Saint don't react | Pass |
| IT-DEPART-04 | RULE-40, Scarlet Woman | Takes over | 5 alive with the Scarlet Woman and another Minion; the Imp leaves | Scarlet Woman is the Imp; the game goes on | Pass |
| IT-DEPART-05 | RULE-40, Scarlet Woman | Too few alive | 4 alive; the Imp leaves | Good wins | Pass |
| IT-DEPART-06 | RULE-30, RULE-40 | Other Minions don't | 5 alive with a Poisoner, no Scarlet Woman; the Imp leaves | Good wins; the Poisoner stays | Pass |
| IT-DEPART-07 | RULE-40 | Dead Imp leaves | The Imp kills themselves and the Poisoner takes over; the old Imp leaves | No second Imp | Pass |
| IT-DEPART-08 | RULE-31, RULE-40 | Evil wins | 3 alive; someone other than the Imp leaves | Evil wins | Pass |
| IT-DEPART-09 | RULE-40 | After the game | Evil has won; the Imp leaves | Evil still wins; nobody is told they're the Imp | Pass |
| IT-DEPART-10 | RULE-40 | On the block | The Saint is on the block and leaves; the day ends | Nobody is executed; the game goes on | Pass |
| IT-DEPART-11 | RULE-40 | Awake at night | The Poisoner leaves while awake, then picks | No poison; the next player wakes | Pass |
| IT-DEPART-12 | RULE-40, Monk | Protection ends | The Monk protects the Chef and leaves; the Imp attacks the Chef | The Chef dies | Pass |
| IT-DEPART-13 | RULE-10, RULE-40 | The Imp leaves during the setup questions | The Scarlet Woman takes over; the first night starts (in `test_setup_departures.gd`) | Evil learns the new Imp as the Demon; the Storyteller picks bluffs for the new Imp only | Pass |
| IT-DEPART-14 | RULE-10, RULE-40 | A Minion leaves during the setup questions | The first night starts (in `test_setup_departures.gd`) | Evil isn't told that they were a Minion, and their role isn't a bluff | Pass |

### 2.36 Role files (`src/data/roles`): `test/integration/test_role_files.gd`

Other tests build their roles in code, so only these notice a missing or wrong file.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-ROLEFILE-01 | §7 | Every role has its file | Load all 22 | Right id, name, team and ability | Pass |
| IT-ROLEFILE-02 | | Two players, one file | Two Slayers from the same file | Separate abilities; the file's own is untouched | Pass |

### 2.37 Claiming the Slayer's shot (`GameManager.claim_day_ability`): `test/integration/test_day_claims.gd`

Anyone may claim to be the Slayer, so a claim alone proves nothing. What the shot itself does is
covered by IT-SLAYER.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-CLAIM-01 | Slayer | Shoots the Imp | Slayer claims on the Imp | Announced; the Imp dies; good wins | Pass |
| IT-CLAIM-02 | Slayer | Misses and bluffs look the same | Slayer at the Chef; Monk and Drunk "Slayer" at the Imp | 3 claims; nobody dies; the Monk protects nobody | Pass |
| IT-CLAIM-03 | Slayer | Already used | Slayer at the Chef, then the Imp | Both announced; the Imp lives | Pass |
| IT-CLAIM-04 | Slayer | Refused claims | At night; at someone who left; by a dead player | Not announced; the shot is kept | Pass |
| IT-CLAIM-05 | Slayer, RULE-30 | Wins during a vote | Imp shot while a vote is open; the vote closes | The game stays over | Pass |
| IT-CLAIM-06 | Slayer, RULE-62 | Poisoned | Poisoned Slayer at the Imp; cured; again | The Imp lives; the shot was spent | Pass |

### 2.38 Giving out roles (`GameSetup`): `test/integration/test_game_setup.gd`

The Storyteller seats the players and gives out roles before the game. Starts with 7 players.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-GSETUP-01 | RULE-07, LOB-04 | Live counts | Give out the Baron; an 8th player joins; take the Baron back | 3/2/1/1; 3/3/1/1; 5/1/1/1 | Pass |
| IT-GSETUP-02 | RULE-07 | Baron leaves the lobby | Full game; remove the Baron's seat | Counts go back; can't start | Pass |
| IT-GSETUP-03 | RULE-04, LOB-05 | Role already taken | Give a player someone else's role | The two swap | Pass |
| IT-GSETUP-04 | RULE-05, RULE-08 | Real players | Move a seat; start; prepare | Ids, seats and roles kept; the Drunk is shown a Townsfolk not in play | Pass |
| IT-GSETUP-05 | LOB-04 | Someone without a role | Full game; clear one role | Can't start | Pass |
| IT-GSETUP-06 | RULE-05, LOB-06 | Random game | 30 games for each count from 1 to 16 | Can start only with 5–15 players, and then always | Pass |
| IT-GSETUP-07 | RULE-05, LOB-06 | Shuffle | 6 roles for 7 players; shuffle 20 times | Same roles, one player still without | Pass |

### 2.39 Moving between phases (`GameManager.next_phase`, `PhaseTimer`): `test/integration/test_phases.gd`

Seats: 0 Imp, 1 Poisoner, 2 Virgin, 3 Saint, 4 Chef, 5 Monk, 6 Empath.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-PHASE-01 | RULE-10, RULE-11 | No execution | Move on from setup to the second dawn | Every phase in order; nominations go straight to dusk | Pass |
| IT-PHASE-02 | RULE-26 | Execution | Someone is on the block; close the day | They're executed in their own phase; then dusk | Pass |
| IT-PHASE-03 | ST-04, ST-08 | During a vote | Move on with a hand up | The vote is counted; nominations stay open | Pass |
| IT-PHASE-04 | ST-04 | Someone is awake | End the night before the Poisoner picks | Too late: the pick does nothing | Pass |
| IT-PHASE-05 | RULE-12 | Night deaths | Nobody dies; then an execution and a night kill | Announced at dawn; not the execution | Pass |
| IT-PHASE-06 | RULE-11, Virgin | One execution a day | Someone is on the block; the Virgin's ability executes a nominator | Straight to dusk; the block isn't executed | Pass |
| IT-PHASE-07 | RULE-40 | Block leaves | The player on the block leaves; close the day | Straight to dusk | Pass |
| IT-PHASE-08 | RULE-14, Saint | Game ends by day | The Saint is executed; move on again | Evil wins; no night starts | Pass |
| IT-PHASE-09 | RULE-41 | Ended by hand | End the game while the Imp is awake; the Imp picks; move on | Nobody dies; the game stays over; the timer stops | Pass |
| IT-PHASE-10 | | Ready in time | Read the night and the day as the phase changes | They're the new ones | Pass |
| IT-PHASE-11 | RULE-13, ST-03, ST-05 | Time runs out | Let the timer end; then extend it | "Time's up" once; same phase; counts down again | Pass |
| IT-PHASE-12 | ST-05 | Paused | Pause and extend; move on | Still paused; the next phase's timer runs | Pass |
| IT-PHASE-13 | ST-02 | New game | Reset with the timer running | The timer stops | Pass |

### 2.40 Game log (`GameLog`): `test/integration/test_game_log.gd`

Seats: 0 Imp, 1 Poisoner, 2 Monk, 3 Slayer, 4 Chef, 5 Recluse, 6 Saint, 7 Drunk.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| IT-LOG-01 | RULE-12 | Night death | The Imp kills the Chef; dawn | Players see nothing until dawn, and never how | Pass |
| IT-LOG-02 | ST-10 | Secrets | Play two nights; end the game; reveal one role at a time | Only phases and dawn deaths until the last role; then everything | Pass |
| IT-LOG-03 | RULE-27, RULE-40 | Votes | 3 hands up; one of them leaves | The 2 that counted | Pass |
| IT-LOG-04 | Slayer | Failed shot | The Slayer shoots the Recluse; the Chef bluffs | Players can't tell them apart | Pass |
| IT-LOG-05 | Poisoner | Poisoned pick | The poisoned Monk protects the Chef; the Imp attacks | The pick is logged; no blocked attack | Pass |
| IT-LOG-06 | RULE-08, Drunk | Starting roles | The Drunk believes they're the Empath | Both roles are logged | Pass |
| IT-LOG-07 | Saint | Game-ending execution | Execute the Saint | Executed, died, then game over | Pass |
| IT-LOG-08 | RULE-41 | Ended by hand | Declare good, then evil | Good wins; logged once | Pass |
| IT-LOG-09 | ST-10 | New game | Reset | An empty log; the last one is still readable | Pass |
| IT-LOG-10 | RULE-25, RULE-40 | Ties | A tie with whoever is on the block; a tie with someone who left meanwhile | Only the first one says who was saved | Pass |

### 2.41 People and spots in a room (`Room`): `test/integration/test_room.gd`

A host and several clients run in one test process, connected over localhost. Only the host uses
`GameManager`.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-ROOM-01 | LOB-02 | Room is created | The creator is host and Storyteller | Pass |
| IT-ROOM-02 | NET-09 | 16th player | Joins as a spectator | Pass |
| IT-ROOM-03 | NET-12 | Same name, and an empty name | "Name (2)"; refused | Pass |
| IT-ROOM-04 | LOB-02 | The host hands the Storyteller role to a player | Host stays host, in that player's seat; everyone gets the warning | Pass |
| IT-ROOM-05 | LOB-02 | A player hands over the role | Refused | Pass |
| IT-ROOM-06 | LOB-02 | The Storyteller leaves the lobby | Spot empty, can't start | Pass |
| IT-ROOM-07 | NET-08 | Host leaves the lobby | Same people, spots and seat order; roles cleared | Pass |
| IT-ROOM-08 | LOB-04 | A player leaves during setup | Seat removed, needed counts change | Pass |
| IT-ROOM-09 | NET-08 | The new host starts a game | Works, and everyone gets their role | Pass |
| IT-ROOM-10 | NET-07 | Roles are given out in the lobby | Nobody but the host's game has them | Pass |
| IT-ROOM-11 | NET-05 | Join, sit, stand up or hand over the Storyteller role mid-game | A new person watches; the rest is refused | Pass |
| IT-ROOM-12 | NET-07 | Clients look for each other | They only reach the host | Pass |
| IT-ROOM-13 | ST-02 | Set a phase's length in the lobby, then play twice | Only the Storyteller may; both games use it, a new room doesn't | Pass |
| IT-ROOM-14 | ST-02, NET-08 | The host leaves after lengths were set | The new host's game uses them | Pass |
| IT-ROOM-15 | LOB-06 | Ask for random roles with 4 players, then with 5 | Refused, and nobody has a role; then the game can start | Pass |
| IT-ROOM-16 | NET-08 | The host reopens the room they already had | Nobody has a role left from the stopped game | Pass |

### 2.42 Requests to the host (`Requests`): `test/integration/test_requests.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-REQ-01 | NET-04 | Nominate, vote, pick and claim, each allowed | Happens on the host | Pass |
| IT-REQ-02 | NET-04 | The same, in the wrong phase | Refused with a reason; nothing changes | Pass |
| IT-REQ-03 | NET-04 | A client's request says it comes from someone else | The real sender is used | Pass |
| IT-REQ-04 | NET-04 | A player sends a Storyteller request (next phase, end game) | Refused | Pass |
| IT-REQ-05 | NET-04 | A host who is a player, not the Storyteller, sends one | Refused | Pass |
| IT-REQ-06 | NET-05 | A spectator nominates or votes | Refused | Pass |
| IT-REQ-07 | NET-07 | A sleeping player sends a night pick | Refused, without saying who is awake | Pass |
| IT-REQ-08 | NET-04 | Unknown id, wrong type, missing or huge data | Refused, no errors | Pass |
| IT-REQ-09 | NET-04 | The same nomination sent twice | Counts once | Pass |
| IT-REQ-10 | NET-04 | A hand raised as the vote closes | Whatever reaches the host first counts | Pass |
| IT-REQ-11 | NET-04 | Someone the host never let in sends a request | Ignored | Pass |
| IT-REQ-12 | ST-05 | Pause, add time and restart the timer | The timer follows | Pass |
| IT-REQ-13 | ST-02 | Set the length of the current phase and of a later one | The current one keeps its time until restarted; the later one uses it | Pass |
| IT-REQ-14 | ST-02 | Lengths and phases that make no sense, and the shortest and longest | Refused; accepted | Pass |
| IT-REQ-15 | NET-04 | A nomination or claim with extra data that names someone else, or is nonsense | Everyone reads the real target while it waits | Pass |
| IT-REQ-16 | ST-13 | Raise or lower a hand after the game ended during a vote, then undo that | Refused; the hands are as they were | Pass |
| IT-REQ-17 | NET-04 | Raise a hand that is up, or lower one that isn't, again and again | Refused, and not kept in the history | Pass |
| IT-REQ-18 | NET-04, ST-13 | Raise and lower a hand many times, then undo a claim | Only the last one is kept in the history; the hands stay as they are | Pass |
| IT-REQ-19 | NET-04 | The Storyteller's own step comes with nonsense as extra data | The question arrives as usual, without targets | Pass |
| IT-REQ-20 | NET-04, RULE-22 | Raise or lower a hand for the vote before, then for this one | Refused; allowed, and still there after an undo | Pass |
| IT-TIMER-01 | RULE-13, ST-05 | A whole night and day; pause, change and restart where there is no timer; someone returns | Only four phases count down; refused; they see the countdown | Pass |

### 2.43 What each person sees (`ViewSender`, `GameView`): `test/integration/test_views.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-VIEW-01 | NET-07 | Search everything sent to each player in a full game | No other player's role, status or night action before the end | Pass |
| IT-VIEW-02 | RULE-08 | The Drunk | Sees the shown role; "Drunk" is never sent | Pass |
| IT-VIEW-03 | RULE-12 | Death at night | Not sent to players until dawn, even to the victim; the Storyteller sees it | Pass |
| IT-VIEW-04 | NET-07 | Private info | Reaches only its receiver and the Storyteller | Pass |
| IT-VIEW-05 | NET-07 | False info while poisoned | Nothing sent says it may be false | Pass |
| IT-VIEW-06 | RULE-10 | Evil learns each other | Good players receive nothing at all | Pass |
| IT-VIEW-07 | NET-07 | The Spy | Receives the Grimoire; nobody else does | Pass |
| IT-VIEW-08 | NET-07 | A saved player, a failed Slayer shot, a poisoned Slayer | Players see nothing, and no difference between the shots | Pass |
| IT-VIEW-09 | NET-05 | Join mid-game | Spectator with the public log only | Pass |
| IT-VIEW-10 | ST-10 | Game over, and every role revealed | Everyone receives the full log | Pass |
| IT-VIEW-11 | RULE-12 | The game ends at night | The deaths are shown | Pass |
| IT-VIEW-12 | NET-07 | A host who plays | Their view hides the same things as any player's | Pass |
| IT-VIEW-13 | NET-07 | The Scarlet Woman becomes the Demon | Only they and the Storyteller are told | Pass |
| IT-VIEW-14 | NET-07 | Someone is awake | Only they and the Storyteller know; they see who they may pick | Pass |
| IT-VIEW-15 | ST-02, ST-05 | Time is added, or the timer is paused | Everyone's countdown follows | Pass |
| IT-VIEW-16 | ST-10 | More than 100 log entries at once | They all arrive, in order | Pass |
| IT-VIEW-17 | ST-06, NET-07 | Who still has to wake, through a night | Only the Storyteller knows, and it follows each step | Pass |
| IT-VIEW-18 | NET-07 | Count the room messages a sleeping player gets during a night, then change something | None; then one for each change | Pass |
| IT-VIEW-19 | RULE-08 | The Imp leaves while the Storyteller still prepares the Drunk | Good wins; the Drunk is never sent "Drunk"; the Storyteller is asked nothing more | Pass |
| IT-VIEW-20 | RULE-26 | The Virgin's ability takes the execution while someone is on the block | Nobody is shown on the block anymore, before dusk too | Pass |
| IT-VIEW-21 | NET-11 | Someone returns while the log is still empty | They are sent the empty log, once | Pass |
| IT-VIEW-22 | RULE-40, RULE-27 | A voter drops with their hand up, then is marked as gone | The hand stays up, then goes; everyone sees as many votes as are counted | Pass |

### 2.44 Dropping, returning and changing host (`Network`): `test/integration/test_reconnect.gd`, `test_host_change.gd`, `test_who_won.gd`, `test_lobby_drops.gd`

A stand-in for the room service (`FakeService`) keeps the join order and picks the next host.
IT-CONN-12 to 14, 17, 20, 21, 24, 28, 29 and 34 are in `test_host_change.gd`, and IT-CONN-35 and
45 to 56 in `test_who_won.gd`. IT-CONN-31 and 36 to 43 are in `test_lobby_drops.gd`.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-CONN-01 | NET-06, RULE-40 | A player drops | Seat held, not Departed, everyone sees "reconnecting" | Pass |
| IT-CONN-02 | RULE-40 | The Demon drops | The game goes on | Pass |
| IT-CONN-03 | NET-06, RULE-40 | The Storyteller marks them as gone | Departed; the Scarlet Woman or the win check applies | Pass |
| IT-CONN-04 | RULE-40 | Marking someone who is connected | Refused | Pass |
| IT-CONN-05 | NET-06, RULE-40 | A player presses Leave | Departed at once | Pass |
| IT-CONN-06 | NET-11 | They return | Same seat and role, plus their private info and the public log | Pass |
| IT-CONN-07 | NET-11 | They return after being marked as gone | Spectator | Pass |
| IT-CONN-08 | NET-11 | They return while awake at night | They are asked to pick again | Pass |
| IT-CONN-09 | RULE-23 | They drop with their hand up, then the vote closes | The hand counts | Pass |
| IT-CONN-10 | NET-13 | The Storyteller drops | Timer paused, requests refused | Pass |
| IT-CONN-11 | NET-13 | The Storyteller returns | Same time left, Grimoire sent again | Pass |
| IT-CONN-12 | NET-13 | The host ends the game while waiting | Lobby, no winner; the absent Storyteller is held as a player | Pass |
| IT-CONN-13 | NET-08 | The host leaves mid-game | Clients drop their view, see why, and are in the lobby with the new host | Pass |
| IT-CONN-14 | NET-08 | The old host returns after that | Their old game is cleared, and they have the same character | Pass |
| IT-CONN-15 | NET-05 | A spectator drops | Nothing changes in the game | Pass |
| IT-CONN-16 | NET-14 | The room service drops mid-game | The game goes on | Pass |
| IT-CONN-17 | NET-08 | Host and next host drop together mid-game | One new host, one lobby | Pass |
| IT-CONN-18 | NET-11 | Return using someone else's public id and name | A new person; the seat stays theirs | Pass |
| IT-CONN-19 | NET-11 | Return while the old connection still looks open | One person; the old connection is closed | Pass |
| IT-CONN-20 | NET-08 | Start a game while people are still finding the new host | Refused | Pass |
| IT-CONN-21 | LOB-02 | Back to the lobby after a finished game, then play again | Same people and seats; nobody is told it was stopped | Pass |
| IT-CONN-22 | NET-05 | A spectator drops and returns | They get the whole game again | Pass |
| IT-CONN-23 | NET-05, NET-11 | The Poisoner is marked as gone while awake, then returns | No role, no question and no private info, like any spectator | Pass |
| IT-CONN-24 | RULE-13 | The host ends a game while its timer is paused | No timer is left over for the next game | Pass |
| IT-CONN-25 | NET-11 | A player drops, then types the room's code with a space and a dash, instead of pressing Return (in `test_lobby_screen.gd`) | It asks first; "Return" gives the same seat and role | Pass |
| IT-CONN-26 | NET-11 | A player drops, then types a wrong code; later their own room is gone | "Room not found"; they can still return, until their own room is gone | Pass |
| IT-CONN-27 | NET-08, NET-11 | What a player sends the host | Nothing that lets the host pass for them at the room service, which still knows them when they return | Pass |
| IT-CONN-28 | NET-08, PLAY-13 | Someone has won, and the host leaves before the lobby | Nobody is told that there was no winner; someone who was away reads who won | Pass |
| IT-CONN-29 | NET-11, PLAY-13 | Someone is away while the game ends and everyone returns to the lobby | They read who won; if nobody wins the next game, they aren't told the old winner | Pass |
| IT-CONN-30 | NET-08 | A host who was away returns after someone else took over (in `test_lobby_screen.gd`) | They see "reconnecting" until the new host lets them in | Pass |
| IT-CONN-31 | NET-11, LOB-09 | Someone drops in the lobby after the roles were given out, then everyone does | Same seat, role and character when they return in time | Pass |
| IT-CONN-32 | NET-13 | The Storyteller leaves a game on purpose (in `test_lobby_screen.gd`) | Everyone reads that they left, not that they may return; the host can end the game | Pass |
| IT-CONN-33 | NET-11 | Return with a room that an older version of the game saved, without the second secret | Same seat and role, and the room service knows them from then on | Pass |
| IT-CONN-34 | NET-08, PLAY-13 | The next host was away since someone won, and the host leaves during the next game | Nobody is told that the old winner won this one | Pass |
| IT-CONN-35 | NET-08, PLAY-13 | Two people are away when someone wins, then the host leaves and one of the two becomes the host | Both read who won, from those who saw it | Pass |
| IT-CONN-36 | NET-11 | Someone is away in the lobby for too long | Their seat is free after 60 seconds | Pass |
| IT-CONN-37 | NET-11 | Someone drops, returns, and drops again within the minute | They get a new minute | Pass |
| IT-CONN-38 | LOB-02, NET-11 | The Storyteller drops in the lobby, with and without a free seat | The spot is empty and the roles are taken back; they're held as a player, or a spectator, with the same character | Pass |
| IT-CONN-39 | LOB-03 | Start while a spectator is away | It starts, and they can return to watch | Pass |
| IT-CONN-40 | NET-11 | A player is away while the game ends | Same seat and character for one minute, then the seat is free | Pass |
| IT-CONN-41 | LOB-02 | Give the Storyteller to someone who is away | Refused | Pass |
| IT-CONN-42 | NET-11 | A spectator's minute ends after the game has started | They are held until then, then gone, and the game goes on | Pass |
| IT-CONN-43 | NET-08 | After a host change, someone drops while the Storyteller is still finding the new host | The Storyteller keeps the spot | Pass |
| IT-CONN-44 | LOB-02, NET-07 | The Storyteller drops in the lobby after dealing, and returns as a player | The roles they dealt are no longer on their screen | Pass |
| IT-CONN-45 | NET-08, PLAY-13 | The same after going back to the lobby, and those who saw the end find the new host last | First told that there was no winner, then who won | Pass |
| IT-CONN-46 | NET-04 | Nonsense about who won, then two different answers | Nonsense is ignored; of two people who know as much, the first one counts | Pass |
| IT-CONN-47 | PLAY-13 | An answer about an older game than the last one | Ignored | Pass |
| IT-CONN-48 | PLAY-13, ST-13 | Someone drops after a win, the win is undone, the host leaves, and they return | Everyone reads that there was no winner, whoever returns too | Pass |
| IT-CONN-49 | PLAY-13, ST-13 | Someone is away while a win is undone and the other side wins, then the host leaves | They read who really won | Pass |
| IT-CONN-50 | PLAY-13, ST-13 | The next host was away while a win was undone, and the host leaves | Everyone reads that the game ended without a winner, the new host too | Pass |
| IT-CONN-51 | NET-08, PLAY-13 | Only the old host saw who won, and returns as an ordinary person | Everyone then reads who won | Pass |
| IT-CONN-52 | PLAY-13, ST-13 | The new host missed the end; first someone returns who saw a win undone, then someone who missed that | Everyone reads once that there was no winner | Pass |
| IT-CONN-53 | PLAY-13, ST-13 | The same, but the other side won in the end, and whoever missed the undo returns first | Everyone ends up reading who really won | Pass |
| IT-CONN-54 | PLAY-13, ST-13 | The new host saw a win but missed that it was undone, and that the other side won | They and everyone who was away end up reading who really won | Pass |
| IT-CONN-55 | PLAY-13, ST-13 | Someone saw a win, and was away while it was undone and the other side won | Back in the lobby, they read who really won | Pass |
| IT-CONN-56 | NET-04 | A stranger joins after the host left, and returns with a made-up winner | Ignored | Pass |

### 2.45 Ways to connect (`Transport`): `test/integration/test_transport.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-LINK-01 | NET-03 | Play over another method (WebSocket) that takes a moment to open | Same game, same result | Pass |
| IT-LINK-02 | NET-01 | Room is open | Everyone in it has the code | Pass |
| IT-LINK-03 | NET-01 | Empty, nonsense and impossible codes, then the right one | "Room not found"; joins | Pass |
| IT-LINK-04 | NET-03 | The method can't open or join a room | Refused with the reason; not in a room | Pass |
| IT-LINK-05 | NET-12 | Host a room without a name | Refused; nothing left open | Pass |
| IT-LINK-06 | NET-03 | Leave before the room has opened | It never opens | Pass |
| IT-LINK-07 | MENU-01 | The service answers, but the host can't be reached; then there is a new host | Told that it failed after a minute; a new host gets a new minute | Pass |
| IT-LINK-08 | NET-14 | The service closed the room while everyone was cut off from it | The game goes on, and the host knows that the room is closed | Pass |
| IT-LINK-10 | MENU-01 | Every attempt to reach the host fails by itself | Told that it failed after a minute, all attempts together | Pass |
| IT-LINK-11 | NET-11 | It took a while to connect, then the connection drops | A whole minute to return | Pass |
| IT-LINK-12 | NET-14 | The service refuses someone who is still connected, for another reason than a closed room | They play on; without the host, they are told the real reason | Pass |

### 2.46 Undo (`History`): `test/integration/test_undo.gd`

Side 0 is the Storyteller. The players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer,
6 Virgin and 7 Empath, unless a case says otherwise.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-UNDO-01 | ST-13 | Undo the Poisoner's pick | Poison gone; they pick again | Pass |
| IT-UNDO-02 | ST-13 | Undo an Imp's kill of themselves | Old Imp back; the Minion has their old role | Pass |
| IT-UNDO-03 | ST-13 | Undo a closed vote | Hands back; last votes returned | Pass |
| IT-UNDO-04 | ST-13 | Undo a Slayer's shot, a Virgin's execution | Can be used again | Pass |
| IT-UNDO-05 | ST-13 | Undo a phase change | Old phase with its time left | Pass |
| IT-UNDO-06 | ST-13 | Undo dawn at once, and after an action | Works; refused, even after undoing that action | Pass |
| IT-UNDO-07 | ST-13 | Undo after someone left | They stay gone | Pass |
| IT-UNDO-08 | ST-13 | Undo sent info, then send other info | Only the new info remains; the log keeps both | Pass |
| IT-UNDO-09 | ST-13 | Undo at night | Uninvolved players receive nothing | Pass |
| IT-UNDO-10 | ST-13 | Nothing to undo, or after a role was revealed | Refused | Pass |
| IT-UNDO-11 | ST-13 | Undo everything in a night and repeat it | Exactly the same game | Pass |
| IT-UNDO-12 | ST-13 | Undo the action that ended the game, before any reveal | The game goes on | Pass |
| IT-UNDO-13 | ST-13 | Read what undo would take back | Only the Storyteller sees it, with a warning if people saw the result | Pass |
| IT-UNDO-14 | ST-13, NET-04 | A player asks to undo | Refused; nothing changes | Pass |
| IT-UNDO-15 | ST-13 | Undo by day | Everyone is told; nobody learns what was undone | Pass |
| IT-UNDO-16 | ST-13 | Undo a nomination whose vote has hands up | No nomination, no hands; both may nominate again | Pass |
| IT-UNDO-17 | ST-13 | Undo while the timer is paused, or after time ran out | The current phase keeps its time | Pass |
| IT-UNDO-18 | ST-13 | Undo a claim made during a vote, after more hands went up and down | The hands stay as they are | Pass |
| IT-UNDO-19 | ST-13 | During the first night, go back to the choices made before it | They're asked again; settled once the day has begun | Pass |
| IT-UNDO-20 | ST-13 | Undo a winner declared at night | The night goes on; everyone is told, since they saw the end | Pass |
| IT-UNDO-21 | ST-13 | Undo a second nomination with hands up, then undo closing the first vote | The first vote has only its own hands | Pass |
| IT-UNDO-22 | ST-13, RULE-40 | The Imp leaves, which ends the game; undo twice | Refused, with the reason, and nothing is lost | Pass |
| IT-UNDO-23 | ST-13, ST-14 | Close a vote | Undo warns that people have seen it | Pass |
| IT-UNDO-24 | ST-13 | P4 and P7 raise their hands, someone makes a claim, P4 lowers and raises again; then play it again | The voters are in the same order, by seat | Pass |
| IT-UNDO-25 | ST-13, RULE-40 | Undo the start after the Fortune Teller, the Drunk, the red herring or the Imp has left (in `test_setup_departures.gd`) | Every question that is left is asked again, and the game can start | Pass |
| IT-UNDO-26 | ST-13, RULE-40 | The Imp kills themself and a Minion takes over; the old Imp leaves; undo the kill | Refused, with the reason; the game stays as it was and goes on | Pass |
| IT-UNDO-27 | ST-13, RULE-40 | The Imp kills someone, then someone leaves and only 2 are left; undo the kill | The game goes on, with one more alive | Pass |

### 2.47 Waiting for the Storyteller: `test/integration/test_decisions.gd`, `test_confirming.gd`, `test_answers.gd`

Side 0 is the Storyteller. The players are 1 Imp, 2 Poisoner, 3 Monk, 4 Undertaker, 5 Slayer,
6 Virgin and 7 Empath, unless a case says otherwise. IT-ASK-24 is in `test_answers.gd`. What
players do, and doing it for them, is in `test_confirming.gd`.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-ASK-01 | ST-11 | Healthy Empath | The Storyteller must confirm the true answer; nothing sent before | Pass |
| IT-ASK-02 | ST-11 | Poisoned Empath and the Drunk | True answer first; a false one is allowed | Pass |
| IT-ASK-03 | ST-11 | Healthy player, false answer | Refused; still waiting | Pass |
| IT-ASK-04 | ST-11 | Compare the messages for a healthy and a poisoned player | Same messages in the same order | Pass |
| IT-ASK-05 | ST-12 | Imp attacks the Mayor, and an ordinary player | The Imp sees the same thing both times | Pass |
| IT-ASK-06 | ST-12 | Slayer shoots the Recluse, someone else, and a bluffer shoots | Everyone sees the same wait | Pass |
| IT-ASK-07 | ST-12, RULE-63 | Spy nominates the Virgin | Asked how they look; execution or a vote | Pass |
| IT-ASK-08 | ST-11, RULE-63 | Chef next to a Recluse with two evil neighbours | Asked for each pair, naming both players | Pass |
| IT-ASK-09 | ST-11 | Start with a Drunk, a Fortune Teller and 7 players | Every choice is made before the first night | Pass |
| IT-ASK-10 | ST-12 | A pick is sent back | They pick again; nothing happened | Pass |
| IT-ASK-11 | ST-12 | Someone other than the Storyteller answers, confirms or undoes | Refused | Pass |
| IT-ASK-12 | ST-12 | Unknown option, wrong type, answer when nothing is asked | Refused, no errors | Pass |
| IT-ASK-13 | ST-12 | Second nomination while one waits; hands during a claim | Told to wait; hands still work | Pass |
| IT-ASK-14 | ST-12 | The nominator leaves while it waits | The nomination is dropped | Pass |
| IT-ASK-15 | ST-12 | The Storyteller drops and returns | Same question | Pass |
| IT-ASK-16 | ST-12 | An execution would end the game | Told who would win; nobody else learns it before confirming | Pass |
| IT-ASK-17 | ST-06, RULE-12 | Pick list after a death tonight | Living first; the victim still among them | Pass |
| IT-ASK-18 | ST-16 | The Storyteller picks for the Monk who is awake | Same effect; the Monk sees who was picked, nobody else does | Pass |
| IT-ASK-19 | ST-16 | The Storyteller picks someone not allowed, when nobody is awake, or while the player's pick waits | Refused; nothing changes | Pass |
| IT-ASK-20 | NET-07 | Another player picks for whoever is awake | Refused, without saying who is awake | Pass |
| IT-ASK-21 | ST-16 | The Storyteller nominates, claims and raises a hand for a player | Same rules and limits as for the player; marked as done by the Storyteller | Pass |
| IT-ASK-22 | ST-16 | The Storyteller nominates for a dead player, or one who already nominated | Refused | Pass |
| IT-ASK-23 | NET-04 | A player nominates in someone else's name | Refused | Pass |
| IT-ASK-24 | ST-11 | Every kind of form: a good answer, then wrong and nonsense ones | Taken; refused, and back to the default | Pass |
| IT-ASK-25 | ST-12 | Confirm the same question twice | The next question stays open | Pass |
| IT-ASK-26 | ST-12, ST-13 | Undo after the first of several questions, and again | Back one question; then the action never happened | Pass |
| IT-ASK-27 | ST-12, NET-07 | Other steps, and a sleeping player's pick, while a question waits | Refused; the sleeper gets the usual answer | Pass |
| IT-ASK-28 | ST-12, RULE-40 | The question is about someone who then leaves | Asked again without them | Pass |
| IT-ASK-29 | ST-12, RULE-40 | The player who would be told leaves | No question; the game goes on | Pass |
| IT-ASK-30 | ST-12 | Send back the start of the game, an older question, or nonsense; or not as the Storyteller | Refused; the question stays | Pass |
| IT-ASK-31 | NET-07 | Someone asleep sends requests before and while a pick waits | Same answers both times, and no messages | Pass |
| IT-ASK-32 | ST-12, ST-13 | The Recluse registering as the Imp would end the game | Told who would win; can go back and choose again | Pass |
| IT-ASK-33 | ST-12, RULE-40 | The Imp leaves while a pick waits | Good wins; nothing waits anymore | Pass |
| IT-ASK-34 | ST-12, NET-11 | Someone whose pick waits drops and returns | Still waiting | Pass |
| IT-ASK-35 | ST-12, NET-07 | A player nominates or claims while the Storyteller's own step waits | "Not now", without saying that something waits; the Storyteller is told to wait | Pass |
| IT-ASK-36 | ST-12, RULE-40 | Someone whose pick waits is marked as gone | Nothing waits anymore, and nobody is poisoned; the next player can be woken | Pass |
| IT-ASK-37 | ST-12, RULE-40 | The Saint is about to be executed and leaves while the Storyteller is asked to confirm | The day goes on until the Storyteller presses again | Pass |
| IT-ASK-38 | ST-12, RULE-40 | The Slayer's shot would end the game, and someone else leaves while the Storyteller is asked | Asked again, and the shot isn't lost | Pass |

### 2.48 Dusk: `test/integration/test_dusk.gd`

IT-DUSK-06 is in `test_views.gd`.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-DUSK-01 | RULE-16 | A day with an execution, and one without | Dusk after both, then night | Pass |
| IT-DUSK-02 | RULE-16 | The execution ends the game, or the Mayor wins | No dusk | Pass |
| IT-DUSK-03 | RULE-16 | Nominate, vote and claim at dusk | Refused | Pass |
| IT-DUSK-04 | RULE-16 | Poisoned during the day | Still poisoned at dusk, cured when the night starts | Pass |
| IT-DUSK-05 | RULE-16 | The Demon leaves at dusk | Good wins, or the Scarlet Woman takes over | Pass |
| IT-DUSK-06 | RULE-16 | The Virgin's ability took the execution while someone was on the block | Nobody is shown on the block at dusk | Pass |

### 2.49 Revealing the roles: `test/integration/test_reveal_roles.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-END-01 | ST-15 | The game ends | Players know the winner; no role, secret entry or status is sent | Pass |
| IT-END-02 | ST-15 | Reveal one role | Everyone sees that role only | Pass |
| IT-END-03 | ST-15 | Reveal the Drunk and the Imp | Their real roles, not what the Drunk was shown | Pass |
| IT-END-04 | ST-15 | Reveal the rest | Full Grimoire and log | Pass |
| IT-END-05 | ST-15 | Reveal before the end, or by someone else | Refused | Pass |
| IT-END-06 | ST-15 | Someone returns in the middle of revealing | They see what was revealed so far | Pass |
| IT-END-07 | ST-15, RULE-40 | Players left during the game and after it | Their roles are revealed too | Pass |
| IT-END-08 | ST-15 | A new game after a revealed one | Everything is hidden again | Pass |
| IT-END-09 | ST-15 | Reveal a Scarlet Woman who became the Imp | The role they started with, in the list and in the log | Pass |

### 2.50 Main menu and lobby (`Main`): `test/integration/test_lobby_screen.gd`

These press the real buttons, with several people connected.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-LOB-01 | MENU-01, NET-01 | Create a room, then join with a code in small letters | Both see the same people | Pass |
| IT-LOB-02 | MENU-01, NET-01 | Wrong code | Told why; the name stays; can try again | Pass |
| IT-LOB-03 | MENU-01, NET-09 | Full room | Told why; the connection is closed | Pass |
| IT-LOB-04 | LOB-03 | 4 players, then 5, then roles | Start is disabled with the reason until ready | Pass |
| IT-LOB-05 | LOB-04 | Someone joins or leaves after dealing | Start is disabled again | Pass |
| IT-LOB-06 | LOB-02 | The host hands over the Storyteller and plays | Everyone is warned; the host's screen shows no role | Pass |
| IT-LOB-07 | LOB-02 | The Storyteller leaves | Everyone is told; only the host can choose a new one | Pass |
| IT-LOB-08 | NET-08 | The host leaves the lobby | The next host gets the host's buttons | Pass |
| IT-LOB-09 | NET-11 | Connection lost mid-game, game restarted | "Return" brings back the same role | Pass |
| IT-LOB-10 | NET-11 | Cancel while returning | Can still return | Pass |
| IT-LOB-11 | LOB-07, RULE-08 | The Drunk, before and after the Storyteller is ready | Nothing, then the shown role | Pass |
| IT-LOB-12 | NET-08 | The host leaves mid-game | Back in the lobby and told why | Pass |
| IT-LOB-13 | NET-04 | Every refusal and stop reason | Has a message | Pass |
| IT-LOB-18 | LOB-02 | Deal roles, then the Storyteller takes a seat | Roles taken back | Pass |
| IT-LOB-19 | LOB-01 | Someone joins while others are listed | The other rows stay, so a press still counts | Pass |
| IT-LOB-28 | LOB-02 | The Storyteller hands it over; a player tries to | Works; refused | Pass |
| IT-LOB-29 | LOB-02 | Hand it to a seated player, with 5 and with 15 seated | The old Storyteller has exactly that seat, and nobody else's changes | Pass |
| IT-LOB-30 | LOB-02 | Hand it to a spectator, also when 10 are watching | The old Storyteller watches | Pass |
| IT-LOB-34 | LOB-02, NET-07 | Hand it over after dealing | It asks first; nobody is left with a role, and the new Storyteller was sent none | Pass |
| IT-LOB-35 | LOB-02 | Hand it to themselves, or to someone who just left | Refused; the roles stay | Pass |
| IT-LOB-36 | LOB-02 | The Storyteller drops in the lobby, then returns | Everyone is told; roles taken back; they're a player | Pass |
| IT-MENU-12 | NET-16 | The host is in a browser, or a player is, then the host leaves | Only the host is warned; so is the new host, next to the warning that the host plays | Pass |
| IT-LOB-37 | NET-13 | The Storyteller drops in a game | Everyone sees the wait; only the host can end the game; it goes on when they return | Pass |
| IT-LOB-45 | NET-11, MENU-01 | Press "Back to the menu" while reconnecting | The menu offers Return, which brings back the same role | Pass |
| IT-LOB-47 | NET-11 | Marked as gone, then returns | The screen says they are watching | Pass |
| IT-LOB-49 | LOB-02, LOB-03 | A spectator, then a player, is away in the lobby | Start only waits for the player; "Make Storyteller" is disabled for them (the host's own check is IT-CONN-41) | Pass |
| IT-LOB-50 | NET-13, PLAY-13 | The Storyteller drops, then leaves, after someone won | The host can go back to the lobby, and isn't asked to end the game without a winner; once the Storyteller left, nobody reads that the roles are about to be shown | Pass |
| IT-LOB-51 | NET-13 | The Storyteller returns while the host is asked whether to end the game | The question closes | Pass |
| IT-LOB-52 | NET-14 | The service closed the room, in the lobby and during a game | Only the host sees a note about it, and it stays | Pass |
| IT-LOB-53 | NET-13, NET-14 | The Storyteller drops from a closed room | The host isn't told to wait for them, and can end the game | Pass |
| IT-LOB-48 | NET-11 | A second copy of the game on one computer types the code, and joins as someone new | A new person without a role; the first copy stays in its seat | Pass |
| IT-MENU-04 | MENU-01 | Every font in the theme | Has é, ñ and ü, and is only used at multiples of its own size | Pass |
| IT-MENU-05 | § | Every `@export` slot in every screen | Filled in | Pass |

### 2.51 Settings and credits (`Settings`, `SettingsPanel`, `CreditsPanel`): `test/integration/test_settings.gd`

Tests run without a window, so full screen itself is checked by hand.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-MENU-01 | MENU-02 | Change every setting, or create a room with a name, then restart the game | All still there, and applied | Pass |
| IT-MENU-02 | MENU-02 | The settings file is damaged, or holds impossible values | The usual settings; those that make sense are kept | Pass |
| IT-MENU-03 | MENU-02 | Fewer animations | Everything opens at once | Pass |
| IT-MENU-06 | MENU-02 | Press Escape or Back, or the game starts | The settings close | Pass |
| IT-MENU-07 | MENU-02 | Press a button, start the game, then go back to the lobby | A click; the music stops, then plays again | Pass |
| IT-MENU-08 | NET-11 | Return to a room with an empty name field | The remembered name stays | Pass |
| IT-MENU-09 | MENU-03 | Open the credits, then press Back or Escape, or get into a room | They close | Pass |
| IT-MENU-11 | MENU-04 | Open the menu | It shows the version from the project settings | Pass |
| IT-MENU-10 | MENU-02 | The fog behind the menu, with fewer animations and with the menu hidden | It moves; it stands still | Pass |

### 2.52 Choosing roles and seats (`RolePicker`, `MemberList`): `test/integration/test_lobby_setup.gd`

The dragging uses real mouse events.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-LOB-14 | LOB-05 | Give a role someone else has, then take it back | The two swap, on screen too; then nobody has it | Pass |
| IT-LOB-15 | RULE-07, LOB-03 | Give out the Baron with 7 players, then take it back; also with 4 players | 3 Townsfolk and 2 Outsiders, then 5 and 0; with 4 there is nothing to aim for | Pass |
| IT-LOB-16 | LOB-04 | Move the first player down and up with the buttons | One seat each time; roles stay with their players; the first can't go up, nor the last down | Pass |
| IT-LOB-17 | LOB-04 | The player being given a role leaves, or starts watching | The list of roles closes | Pass |
| IT-LOB-27 | LOB-04 | A player, or a host who plays, tries to change the seat order | They can't drag and have no buttons for it, and the host refuses | Pass |
| IT-LOB-31 | LOB-04 | Drag the first player to the end, back to the front, and one place down or up | Exactly where the line was | Pass |
| IT-LOB-32 | LOB-04 | Drop a player on themselves, next to themselves, or outside the list | Nothing is sent; the line disappears | Pass |
| IT-LOB-33 | LOB-04 | The dragged player leaves, or others come and go, during the drag | No errors; the right player moves, or nobody | Pass |
| IT-LOB-38 | LOB-06 | Shuffle | The same roles, for other players | Pass |

### 2.53 Choosing a character (`Looks`, `LookPicker`): `test/integration/test_lobby_looks.gd`

The outline and the grey can't be tested without a screen, so they are checked by hand in both renderers.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-LOB-20 | LOB-09 | Two people choose the same character at once | The first gets it; the second keeps theirs and is told | Pass |
| IT-LOB-21 | LOB-09 | A made-up character, someone else's, one for another person, or during a game | Refused, or only changes your own | Pass |
| IT-LOB-22 | NET-08, NET-11 | The host changes, or someone returns mid-game | Everyone keeps their character | Pass |
| IT-LOB-26 | LOB-09 | Every character in `Looks` | Listed once, with a portrait and standing and walking pictures; enough for a full room | Pass |
| IT-LOB-39 | LOB-09 | Fill the room, then someone leaves | All different; theirs is free again | Pass |
| IT-LOB-40 | LOB-09 | Choose one on screen, also one that was just taken | Shown in every list once the host agrees; taken ones say who has them | Pass |
| IT-LOB-41 | LOB-04, LOB-09 | Open the characters while giving out roles, and the other way round | Only one of the two is open | Pass |
| IT-LOB-42 | LOB-09, NET-08 | Point at a character while the lobby changes; someone is reconnecting | The large portrait stays; they are grey, and the words say so | Pass |
| IT-LOB-46 | LOB-09, NET-11 | A spectator drops and returns during a game | Same character, and newcomers don't get it meanwhile | Pass |

### 2.54 Phase lengths, removing someone and dealing (`PhaseLengths`, `Requests`): `test/integration/test_lobby_control.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-LOB-23 | LOB-10 | Remove a player with a role, the Storyteller, or someone who is away | It asks first; they are told why and can join again; Start is disabled, or the roles are taken back | Pass |
| IT-LOB-24 | LOB-10 | Someone else removes a person, the host removes themselves or nobody, or during a game | Refused; no button for it | Pass |
| IT-LOB-25 | ST-02 | Phase lengths: typed, with the buttons, too short, too long, or nonsense | Kept within 5 seconds and an hour, or left as they were; everyone sees them; only the Storyteller changes them | Pass |
| IT-LOB-43 | LOB-06 | Deal random roles after nothing, after random ones, and after picking one | Only asks when a picked role would be lost | Pass |
| IT-LOB-44 | ST-02 | Someone joins while the Storyteller is typing a length | What they typed stays | Pass |

### 2.55 The number of seats (`Room`, `Requests`, `LobbyScreen`): `test/integration/test_lobby_seats.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-SEATS-01 | LOB-08 | 7 seats, all taken, then someone joins | They watch, until a seat is added or free | Pass |
| IT-SEATS-02 | LOB-08, RULE-03 | Fewer seats than players, under 5, over 15, or not a number | Refused; nobody loses their seat | Pass |
| IT-SEATS-03 | LOB-08 | Two spectators want the last seat at once | One gets it; the other is told | Pass |
| IT-SEATS-04 | LOB-08, NET-09 | The Storyteller moves a player to watching, and back | Works, and their role is free; not into a full table, nor when 10 are watching | Pass |
| IT-SEATS-05 | LOB-08 | Someone else moves a person or sets the number; the Storyteller moves nobody; during a game | Refused; no buttons for it | Pass |
| IT-SEATS-06 | NET-08 | The host leaves after the number was set | The new host keeps it | Pass |
| IT-SEATS-07 | LOB-08 | The buttons for the number | One seat each time; disabled at 5, at 15, and at the number of players | Pass |
| IT-SEATS-08 | LOB-08 | A player or a spectator is chosen, with 15 players, long names and every notice | It all fits in the smallest window; the name is there once | Pass |

### 2.56 The table and the role card (`PlayerList`, `PlayerCircle`, `PlayerMarks`, `PhaseBar`, `RoleCard`): `test/integration/test_game_table.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-TABLE-01 | PLAY-01 | 5 to 15 players with the longest names and every mark at once, as a player and as the Storyteller; every role revealed | All of it fits in 640 x 360; nothing overlaps or is wider than its place | Pass |
| IT-TABLE-02 | PLAY-01, RULE-12 | Someone dies at night | Only the Storyteller sees it before dawn | Pass |
| IT-TABLE-03 | PLAY-01, NET-06 | Someone drops, returns, then leaves | Their marks follow; they still look the same | Pass |
| IT-TABLE-04 | PLAY-02, NET-07 | Roles and statuses, for the Storyteller, players and a spectator | Only the Storyteller sees them, and both roles of the Drunk | Pass |
| IT-TABLE-05 | PLAY-01 | Hands go up, then the vote closes | Hands show, then who is on the block | Pass |
| IT-TABLE-06 | PLAY-01 | In the list and in the circle: choose players when nobody asked, more than asked, twice the same, and while someone drops | Nothing; the first one makes room; let go; the choice stays | Pass |
| IT-TABLE-07 | PLAY-03, RULE-13 | A phase with a timer, paused, time up, and a night | The time, "(paused)", "Time's up", nothing | Pass |
| IT-TABLE-08 | PLAY-01 | Click players with the mouse, in the list and in the circle | They are chosen; nothing lies in the way | Pass |
| IT-TABLE-09 | PLAY-01 | A player, a spectator and the Storyteller | The list, with seat numbers, for the first two; the circle for the Storyteller | Pass |
| IT-TABLE-10 | PLAY-01, PLAY-02 | Every mix of marks and statuses; a hand goes up and down | One note at most, the most important one; every status for the Storyteller | Pass |
| IT-TABLE-11 | PLAY-01 | Someone is executed; every character when dead | They turn grey and lie down; every character has a picture for it | Pass |
| IT-TABLE-12 | PLAY-01 | Someone leaves after the game | "Left the game", not "reconnecting" | Pass |
| IT-TABLE-13 | ST-15 | A Poisoner became the Imp; every role revealed | "Poisoner", for the Storyteller too, who saw "Imp" during the game | Pass |
| IT-CARD-01 | PLAY-04, LOB-07 | Before the start, at the start, hidden, and opened again | Only opens by itself at the start | Pass |
| IT-CARD-02 | PLAY-04 | The Imp dies by their own hand | The new Imp sees the card again | Pass |
| IT-CARD-03 | PLAY-04, RULE-08 | The Drunk's card | The role they think they have | Pass |
| IT-CARD-04 | PLAY-04 | All 22 roles | Each is explained, and fits on the card | Pass |
| IT-CARD-05 | PLAY-04 | The Storyteller | No card and no button | Pass |

### 2.57 The night on screen (`PlayerPanel`, `StorytellerPanel`): `test/integration/test_game_night.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-NIGHT-UI-01 | PLAY-05, PLAY-06, ST-06 | 15 players with every role that wakes: two nights with buttons only | They wake in the night order, act, and read the right thing; last night's news is gone | Pass |
| IT-NIGHT-UI-02 | PLAY-05, RULE-12 | Compare every sleeping screen, and a spectator's, before and while others act | Exactly the same | Pass |
| IT-NIGHT-UI-03 | PLAY-05, ST-12 | A pick is sent back | They're told, nothing is chosen anymore, and the new pick counts | Pass |
| IT-NIGHT-UI-04 | NET-11 | Someone drops while awake and returns | They can still choose | Pass |
| IT-NIGHT-UI-05 | PLAY-07, ST-16 | The Storyteller clicks for someone | It asks first; it counts as theirs | Pass |
| IT-NIGHT-UI-06 | PLAY-07 | The Storyteller skips someone, and the next one doesn't choose anyone | It asks first; the next question opens at once | Pass |
| IT-NIGHT-UI-07 | PLAY-07, ST-13 | Undo what someone learns, or put it off | It doesn't open again by itself, so undo can go further back | Pass |
| IT-NIGHT-UI-08 | PLAY-07 | The main button through a night and a day | It always names the next step | Pass |
| IT-NIGHT-UI-09 | PLAY-06 | News isn't read before the day starts, then it is | It stays, then doesn't come back | Pass |
| IT-NIGHT-UI-10 | PLAY-04, PLAY-05 | Someone wakes with their role card open | The card is put away | Pass |
| IT-NIGHT-UI-11 | PLAY-01 | A night with 15 players, the Spy and the Fortune Teller | Everything fits in 640 x 360, and the Storyteller's panel covers nobody | Pass |
| IT-NIGHT-UI-12 | PLAY-07, ST-16 | The Storyteller skips someone, and the next one also chooses | The choice starts again, with the number and the players for that role | Pass |
| IT-NIGHT-UI-13 | PLAY-07, ST-13 | Skip, say no, then undo twice | The question about what someone learns doesn't open by itself | Pass |
| IT-NIGHT-UI-14 | PLAY-07, NET-04 | A Storyteller who isn't the host clicks the main button twice, at night and by day | One step each time | Pass |
| IT-NIGHT-UI-15 | PLAY-07, ST-13 | Skip the last one who wakes, then undo until someone who learned something | The question about what they learn doesn't open by itself | Pass |
| IT-NIGHT-UI-16 | PLAY-07 | A Storyteller who hosts double-clicks the main button | One step each time | Pass |
| IT-NIGHT-UI-17 | PLAY-05, PLAY-07 | A player is skipped while they are asked if they are sure of their choice, or if they want to leave | The question about their choice closes; the one about leaving stays | Pass |
| IT-NIGHT-UI-18 | PLAY-05, PLAY-07, RULE-40 | While someone chooses at night, one player drops and another leaves | Whoever dropped can still be chosen; whoever left can't, for the player and the Storyteller; the rest of the choice stays | Pass |
| IT-NIGHT-UI-19 | PLAY-05, RULE-40 | The chosen player leaves while someone is asked if they are sure | The question closes | Pass |

### 2.58 Questions and sentences (`QuestionPanel`, `Wording`): `test/integration/test_game_questions.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-ASK-UI-01 | PLAY-08, ST-11 | Info with nothing to choose | One tap | Pass |
| IT-ASK-UI-02 | PLAY-08, RULE-61 | A poisoned Empath is told a wrong number | The sentence follows, and it says that it isn't true | Pass |
| IT-ASK-UI-03 | PLAY-08, RULE-61 | A poisoned Fortune Teller, who also chose themselves | Yes or no | Pass |
| IT-ASK-UI-04 | PLAY-08, RULE-61 | A poisoned Ravenkeeper is told a wrong role | Never their own role, which would give it away | Pass |
| IT-ASK-UI-05 | PLAY-08 | The Washerwoman: another role, too few players, players who don't fit | It suggests players who fit; can't be sent, and says why | Pass |
| IT-ASK-UI-06 | PLAY-08, RULE-61 | A poisoned Librarian without Outsiders in play | "None in play" is true; an Outsider isn't | Pass |
| IT-ASK-UI-07 | PLAY-08 | A healthy Librarian without Outsiders in play | One tap | Pass |
| IT-ASK-UI-08 | PLAY-08, RULE-10 | The Demon's bluffs, twice the same, then different ones | Refused with a reason; then the game starts | Pass |
| IT-ASK-UI-09 | PLAY-08, RULE-08, RULE-09 | The Drunk's role and the red herring | Both can be changed; only good players can be the red herring | Pass |
| IT-ASK-UI-10 | PLAY-08, RULE-63 | The Recluse next to the Empath | It says who looks at whom, and for what | Pass |
| IT-ASK-UI-11 | PLAY-08, RULE-61 | The Grimoire of a poisoned Spy | Any role can be changed but their own | Pass |
| IT-ASK-UI-12 | PLAY-08 | The Imp attacks the Mayor, then themselves | Someone else dies; the Minion is the new Imp | Pass |
| IT-ASK-UI-13 | PLAY-08, ST-12 | An attack that ends the game | It says who wins first | Pass |
| IT-ASK-UI-14 | PLAY-08 | Someone drops and returns during a question | What was picked stays | Pass |
| IT-ASK-UI-15 | PLAY-08, ST-11 | A Storyteller who hosts double-clicks the answer, with another question after it | Only the first one is answered | Pass |
| IT-ASK-UI-16 | RULE-08 | The Drunk thinks they're the Ravenkeeper, and picks themself | The Storyteller only confirms "Ravenkeeper", without a list; "Drunk" is never sent to them | Pass |
| IT-WORD-01 | PLAY-06 | Every kind of info, for none, one and more | A correct sentence with names | Pass |
| IT-WORD-02 | PLAY-05 | Every role that chooses at night | Has its own instruction | Pass |
| IT-WORD-03 | PLAY-07, PLAY-08 | Every choice and every phase | Has a sentence and a next step, without ids | Pass |

### 2.59 The day and the end on screen (`DayActions`, `DayWording`, `StorytellerPanel`): `test/integration/test_game_day.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-DAY-UI-01 | PLAY-09, PLAY-10, RULE-20 to RULE-23 | Nominate and vote: living, dead, twice, a waiting nomination | The buttons match the rules; the votes follow each hand | Pass |
| IT-DAY-UI-02 | PLAY-09, PLAY-12, RULE-24, RULE-25 | Enough votes, then a tie | Everyone reads who will be executed; then who was saved, and that nobody is on the block | Pass |
| IT-DAY-UI-03 | PLAY-09, RULE-26 | The day ends with an execution | Everyone reads it | Pass |
| IT-DAY-UI-04 | PLAY-09, ST-01 | A Townsfolk nominates the Virgin | Executed at once; no more nominations; her ability is marked as used | Pass |
| IT-DAY-UI-05 | PLAY-10, ST-12 | A nomination is sent back | Only the nominator is told, and can try again | Pass |
| IT-DAY-UI-06 | PLAY-10, ST-14 | Cancel, say no, someone drops, or the phase ends while choosing | Nothing is sent; the choice stays, or goes with the phase | Pass |
| IT-DAY-UI-07 | PLAY-10, ST-01 | A bluff, then the real Slayer hits the Imp | "Nothing happened."; good wins; only the Slayer's ability is marked as used | Pass |
| IT-DAY-UI-08 | PLAY-11 | The Butler votes without their Master; the next day without a new one | A reminder, but no block; then none | Pass |
| IT-DAY-UI-09 | PLAY-12, ST-16 | The Storyteller nominates, votes and claims for a player | The same rules; that player sees it | Pass |
| IT-DAY-UI-10 | PLAY-12, NET-06 | Someone drops at dusk, and someone at night | Can be marked as gone after a question; a pick comes first | Pass |
| IT-DAY-UI-11 | PLAY-09 | A spectator | Reads everything public, without buttons | Pass |
| IT-DAY-UI-12 | ST-13 | A nomination is undone during the vote | Everyone reads it, and the nominator can nominate again | Pass |
| IT-DAY-UI-13 | PLAY-04, PLAY-10 | A vote starts with the role card open, then they open it again | It's put away once, then stays | Pass |
| IT-DAY-UI-14 | PLAY-01 | A day with 15 players, and every button of the Storyteller | Everything fits in 640 x 360, and nothing covers a player | Pass |
| IT-DAY-UI-15 | PLAY-10 | A host who plays double-clicks to raise their hand | It stays up | Pass |
| IT-DAY-UI-16 | PLAY-10, ST-14 | Someone drops, then the phase ends, while a player is asked if they are sure of their nomination | The question stays, then closes | Pass |
| IT-DAY-UI-17 | PLAY-09, RULE-21 | Someone has enough votes, and then nobody can be nominated anymore | Everyone still reads who will be executed | Pass |
| IT-DAY-UI-18 | PLAY-10, RULE-40 | The chosen player leaves while someone is asked if they are sure of their nomination | The question closes, and they can choose someone else | Pass |
| IT-DAY-UI-19 | PLAY-09, RULE-25 | A tie without enough votes, one that clears the block, then the same count again | Only the second one says who was saved | Pass |
| IT-DAY-UI-20 | NET-04, RULE-22 | Press "Raise hand" just as that vote closes and the next one opens | The hand isn't up in the next vote, until they press it again | Pass |
| IT-DAY-UI-21 | PLAY-09, ST-13 | A claim waits during a vote; then it's sent back, confirmed or undone, or someone leaves | The votes so far and the votes needed are always there, with what happened last, for the Storyteller too | Pass |
| IT-DAY-UI-22 | PLAY-10, ST-12 | Whoever was nominated or shot leaves while that waits | Whoever chose them reads that they left, not that the Storyteller sent it back, and can try again | Pass |
| IT-END-UI-01 | PLAY-13, ST-15 | Show one role, then all | Everyone sees exactly those | Pass |
| IT-END-UI-02 | PLAY-13 | Back to the lobby with hidden roles, then a second game | It asks first; nothing is left of the first game | Pass |
| IT-END-UI-03 | PLAY-13, PLAY-04 | The game ends while the role card is open, then they open it again | It's put away, so they read who won; then it stays | Pass |
| IT-END-UI-04 | NET-13, PLAY-04 | The Storyteller drops while the host, who plays, has their role card open | It's put away; the host reads why, and can end the game | Pass |
| IT-END-UI-05 | PLAY-13, ST-14 | The Storyteller double-clicks to show every role, with "Show" under the mouse by the second click | The question stays open, and no role is shown | Pass |

### 2.60 The Storyteller's tools (`Requests`, `ViewSender`, `Room`): `test/integration/test_storyteller_tools.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-TOOL-01 | ST-05 | Less and more time: far too much, almost up, paused, already up | At least 5 seconds and at most an hour stay; less time never adds any; stays paused; only more is possible once time is up | Pass |
| IT-TOOL-02 | ST-05, NET-04 | Times that make no sense | Refused | Pass |
| IT-TOOL-03 | ST-01, NET-07 | Write, change and clear a note, then show every role; nonsense, a very long one, and a player who tries | Nothing sent to anyone else ever has it, nor does the log; refused; cut off | Pass |
| IT-TOOL-04 | ST-01, ST-13, NET-13, NET-08 | Undo, the Storyteller returns, a second game, a new host | Kept; kept; gone; gone | Pass |
| IT-TOOL-05 | ST-07, ST-13 | Announce by day, before the first night and while an action waits, then undo; nonsense, and a player who tries | Everyone hears it; undo takes back the step before it; refused | Pass |

### 2.61 The Storyteller's tools on screen (`StorytellerTools`, `PhaseBar`, `NoteEdit`, `UndoWording`): `test/integration/test_game_tools.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-TOOL-UI-01 | PLAY-14, ST-13 | Every kind of step through a night and a day | The undo button names each one; players don't have it | Pass |
| IT-TOOL-UI-02 | ST-13, ST-14 | Undo something nobody saw, something seen, and while a new step comes in | At once; asks first; takes nothing back and says so | Pass |
| IT-TOOL-UI-03 | PLAY-15, ST-05 | Pause, less, more, reset, and time that ran out | Everyone's time follows; no buttons at night or for players | Pass |
| IT-TOOL-UI-04 | PLAY-17, ST-02 | Change a phase length during the game | The next phase uses it | Pass |
| IT-TOOL-UI-05 | PLAY-12, ST-01 | Type a note while something else happens, click someone else, press Enter, let go; at night, on a poisoned player | Saved for the right player; one short note at most in the circle; players see nothing | Pass |
| IT-TOOL-UI-06 | PLAY-16, ST-07 | Two announcements, then the next phase | Players and spectators read the last one, until the phase ends | Pass |
| IT-TOOL-UI-07 | PLAY-17, ST-09, ST-13 | End the game while a question waits, then after it, then undo | Not possible; asks first; the game goes on | Pass |
| IT-TOOL-UI-08 | PLAY-01 | 15 long names, a note, every button, an announcement and a tie | Everything fits in 640 x 360, and nothing covers a player | Pass |
| IT-TOOL-UI-09 | PLAY-14, ST-13, NET-04 | A Storyteller who isn't the host clicks undo just after a player's choice arrived, and twice in a row | Nothing but the step it named is taken back | Pass |
| IT-TOOL-UI-10 | PLAY-14, ST-13 | A Storyteller who hosts double-clicks undo | One step | Pass |
| IT-TOOL-UI-11 | PLAY-15, ST-05 | A Storyteller who hosts double-clicks pause | It stays paused | Pass |
| IT-TOOL-UI-12 | ST-13, RULE-40 | Undo the start after the Slayer has left, answer one question, then the rest | The button and the question name all the choices before the first night; after that, only the last answer | Pass |

### 2.62 The log on screen (`LogPanel`, `LogWording`): `test/integration/test_game_log_screen.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-LOG-UI-01 | PLAY-18, ST-10, NET-07 | A night and a day, read by the Empath, the Slayer and the Storyteller | The same day for all; only their own info; the Storyteller reads everything | Pass |
| IT-LOG-UI-02 | PLAY-18, ST-10 | The game ends, then every role is revealed | Nothing secret at first; then the same as the Storyteller | Pass |
| IT-LOG-UI-03 | ST-10 | Every kind of entry, choice and announcement | A sentence with names, without ids; what says nothing has no line | Pass |
| IT-LOG-UI-04 | PLAY-18, ST-13 | A claim and a new phase are undone | Players read that a step was taken back; the Storyteller reads which | Pass |
| IT-LOG-UI-05 | PLAY-18 | Open a long log, read the newest and something older while more comes in, with a name full of symbols | Opens at the newest and follows it; stays at the older part; the name is shown as typed | Pass |
| IT-LOG-UI-06 | PLAY-18, RULE-12 | The log is open when someone wakes, when a vote begins, and in a second game | Closes only for whoever is needed; nothing of the first game is left | Pass |
| IT-LOG-UI-07 | PLAY-18, ST-11, ST-12 | The Storyteller reads the log when a question comes, and a player when their pick is sent back | It closes; it can be opened again, until the next question | Pass |
| IT-LOG-UI-08 | PLAY-18 | A vote begins while a player and a spectator read the log | It closes only for the player | Pass |
| IT-LOG-UI-09 | PLAY-18, RULE-25 | A tie clears the block | Everyone reads who it was a tie with | Pass |
| IT-LOG-UI-10 | PLAY-18, RULE-40 | The nominee leaves during the vote about them | Everyone reads that the vote doesn't count, before and after it's closed | Pass |

### 2.63 The menu and sounds during a game (`GameMenu`, `GameSounds`): `test/integration/test_game_menu.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-GAME-MENU-01 | MENU-02 | Change the volume during a game | It works at once, while the game goes on behind it | Pass |
| IT-GAME-MENU-02 | MENU-02 | Leave, say no, then leave | Asks first; then back at the main menu | Pass |
| IT-GAME-MENU-03 | MENU-02 | Escape with each panel open, with nothing open, and in the lobby | Closes that panel only; opens the menu; does nothing | Pass |
| IT-GAME-MENU-04 | MENU-02, PLAY-04 | Escape with the role card open, then again | The card is put away; the menu opens | Pass |
| IT-GAME-MENU-05 | MENU-02 | The log and a question are open when the game ends, then Escape in the lobby | Closes what is open in the lobby | Pass |
| IT-GAME-MENU-06 | MENU-02, NET-11 | Escape while reconnecting | The menu stays closed | Pass |
| IT-SOUND-01 | PLAY-19, RULE-12 | The Poisoner wakes, then the Empath | Each hears it once; nobody else hears anything | Pass |
| IT-SOUND-02 | PLAY-19 | A nomination that waits, then is allowed, an announcement, the end | Quiet at first; then one sound each, for everyone | Pass |
| IT-SOUND-03 | PLAY-19, ST-03 | Time runs out twice, then the phase ends in time | One sound each time; then none | Pass |
| IT-SOUND-04 | PLAY-19, NET-11 | Someone returns after an announcement | Quiet | Pass |
| IT-SOUND-05 | PLAY-19, NET-11 | The connection drops for a moment, with an announcement meanwhile, then another | Quiet; then one sound | Pass |
| IT-SOUND-06 | PLAY-19, NET-11 | Someone returns to a log that comes in parts | Quiet | Pass |
| IT-SOUND-07 | PLAY-19 | Someone leaves before time is up | Quiet at the main menu | Pass |
| IT-SOUND-08 | PLAY-19, ST-13 | Undo back to a phase whose time was up | Quiet, as everyone has heard it | Pass |
| IT-SOUND-09 | PLAY-19, RULE-12 | An announcement at night | Only whoever is awake hears it, and in the morning nobody hears more than the bell | Pass |
| IT-SOUND-10 | PLAY-19, ST-15 | Every role is revealed after many announcements, so the log comes again in parts | Quiet | Pass |
| IT-SOUND-11 | PLAY-19, NET-13 | Time runs out on their screen while reconnecting | Quiet | Pass |
| IT-SOUND-12 | PLAY-19, RULE-25 | A tie clears the block, the same count again, then every role is revealed | One sound for everyone; then none | Pass |

### 2.64 Music and big moments during a game (`GameMusic`, `GameSounds`): `test/integration/test_game_music.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-MUSIC-01 | PLAY-20 | Go through a whole day and night | Music of that mood at night, in the talks, and in the discussion and nominations; none at dawn, in a vote, an execution and at dusk | Pass |
| IT-MUSIC-02 | PLAY-20 | A track ends, many times | After a pause, another track of the same mood follows, never the same one twice in a row | Pass |
| IT-MUSIC-03 | PLAY-20 | From the discussion to the nominations, then a vote begins and closes | The same track goes on; silence; it goes on where it stopped | Pass |
| IT-MUSIC-04 | PLAY-20, PLAY-22, RULE-12 | Someone wakes, chooses and is attacked at night | The music doesn't change for anyone | Pass |
| IT-MUSIC-05 | PLAY-20, NET-11 | Someone returns during the talks | They hear the music of the talks | Pass |
| IT-MUSIC-06 | PLAY-20, MENU-02 | Leave during the talks, and go back to the lobby after the end | The game's music stops, and the menu's plays again | Pass |
| IT-MUSIC-07 | PLAY-20, MENU-02 | Turn the music down to nothing in the settings during a game | Silent, while the sounds still work | Pass |
| IT-MUSIC-08 | PLAY-20 | Good wins; in another game, evil wins; then back to the lobby | The music of the side that won, then the menu's | Pass |
| IT-MUSIC-09 | PLAY-23 | The volume of every mood's tracks | The talks are the quietest and the end is the loudest | Pass |
| IT-MUSIC-10 | PLAY-20 | The Storyteller ends the game during a vote | Only the music of who won; the music that stopped for the vote doesn't come back | Pass |
| IT-MUSIC-11 | PLAY-20 | A track is almost over | It fades out, even if its file ends suddenly; the next one is as loud as before | Pass |
| IT-SOUND-13 | PLAY-21 | A night ends, and a day without an execution | Everyone hears the bell of dawn once, then the one of dusk | Pass |
| IT-SOUND-14 | PLAY-21 | Someone on the block is executed; another day, the Virgin's nominator | One heavy sound each time, for everyone | Pass |
| IT-SOUND-15 | PLAY-21 | Good wins by an execution; in another game, evil wins | Only the sound of the side that won | Pass |
| IT-SOUND-16 | PLAY-21, ST-13 | Undo from the talks to dawn, and from the night to dusk | Quiet; going on again rings the next bell | Pass |
| IT-SOUND-17 | PLAY-21, NET-11 | Someone returns at dawn, and after an execution | Quiet | Pass |
| IT-SOUND-18 | PLAY-22, RULE-12 | One night someone dies, another night nobody does | The same bell | Pass |
| IT-SOUND-19 | PLAY-21 | Back to the lobby while the sound of who won still plays | It stops | Pass |

### 2.65 Hiding the player list, keys and hints (`GameScreen`, `HintButton`): `test/integration/test_game_player_list.gd`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| IT-LIST-01 | PLAY-24 | A player and a spectator use the button and Q, hold Q down, and the phase changes | The list hides and shows, once for each press, and stays as they left it | Pass |
| IT-LIST-02 | PLAY-24 | R and L, for a player, a spectator and the Storyteller | The role card, only for whoever has a role; the log opens, and L closes it | Pass |
| IT-LIST-03 | PLAY-24 | The Storyteller types "q", "r" and "l" in a note, then presses L outside it | Only the note changes; then the log opens | Pass |
| IT-LIST-04 | PLAY-24 | Point at each button; change the key of the list, then remove it | Name, key and what it does, with the new key, which works instead of Q; no key | Pass |
| IT-LIST-05 | PLAY-24, RULE-12 | At night with a hidden list: choose, be sent back, choose again; someone wakes who chooses nobody | It shows only while choosing, then hides; no sleeping screen changes | Pass |
| IT-LIST-06 | PLAY-24, PLAY-10 | By day with a hidden list: nominate and claim, cancel, and be sent back | It shows only while choosing, and Q can't hide it then | Pass |
| IT-LIST-07 | PLAY-24, PLAY-13 | The game ends with a hidden list, then the roles are shown | It comes back once, and can be hidden again | Pass |
| IT-LIST-08 | PLAY-24 | Q, R and L with a window open; then Tab, an arrow key and Q without one | The list and the card stay as they are; the first two go from button to button, and Q still hides the list | Pass |
| IT-LIST-09 | PLAY-24 | The Storyteller presses Q | The circle stays; there is no Players button | Pass |
| IT-LIST-10 | PLAY-24 | Double-click "Nominate" and "Claim Slayer" with a hidden list, so everything moves | They are still choosing, and nobody is chosen | Pass |
| IT-LIST-11 | PLAY-24 | The list shown and hidden in the smallest window | It all fits in 640 x 360; what we do is in the middle when it's hidden | Pass |

---

## 3. End-to-end tests (`test/e2e`)

Whole games through `GameSetup` and `GameManager.next_phase`, with the real role files.
Seats: 0 Imp, 1 Poisoner, 2 Monk, 3 Undertaker, 4 Chef.

| Test ID | Req | Title | Steps | Expected behaviour | Result |
| --- | --- | --- | --- | --- | --- |
| E2E-GAME-01 | RULE-26, RULE-30 | Good wins by execution | First night; day 1: execute the Imp | `game_over(GOOD)` emitted, phase is GAME_OVER | Pass |
| E2E-GAME-02 | RULE-23, RULE-24, RULE-31 | Evil wins at night | Day 1: execute the Chef. Night 2: the poisoned Monk fails to save the Undertaker. Day 2: too few votes. Night 3: the Imp kills the Monk | `game_over(EVIL)` emitted, phase is GAME_OVER | Pass |

### 3.1 Online games: `test/e2e/test_network_game.gd`, `test_webrtc.gd`

E2E-NET-03 to 09 use real WebRTC and the real room service, which the test starts on this computer.
They need Node.

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| E2E-NET-01 | NET-04, NET-07 | A game with 5 clients and a Storyteller, using only requests | Ends with the right winner in every view | Pass |
| E2E-NET-02 | NET-08 | The host leaves mid-game, then a second game is played | The second game finishes | Pass |
| E2E-NET-03 | NET-03 | A game with 5 clients over real WebRTC on one computer | Ends with the right winner in every view | Pass |
| E2E-NET-04 | NET-08 | The host leaves over WebRTC, then someone new joins | The next person hosts, same code | Pass |
| E2E-NET-05 | NET-11 | A player drops and returns over WebRTC | Same seat and role | Pass |
| E2E-NET-06 | NET-14 | The room service stops mid-game, then someone new tries to join, then the host leaves | The game goes on; the new person is refused; without the host, the others are told that the room is gone | Pass |
| E2E-NET-07 | NET-01, NET-10 | Wrong codes, and an older version of the game | Refused, each with its reason | Pass |
| E2E-NET-08 | NET-11 | A player opens the game a second time and returns there | The older copy is told that they connected from another copy; nobody is there twice | Pass |
| E2E-NET-09 | NET-08, NET-11 | The host does the same | The older copy stops hosting, and the next person is the only host | Pass |
| E2E-ASK-01 | ST-12, ST-13, ST-16 | A whole online game with wrong steps sent back or undone | Same winner and deaths as without the mistakes | Pass |
| E2E-PLAY-01 | PLAY-05 to PLAY-13 | A whole game with 5 players and a Storyteller, using only the buttons on their screens: good executes the Imp | Everyone reads that good wins, sees every role, and is back in the lobby | Pass |
| E2E-PLAY-02 | PLAY-05 to PLAY-13 | The same, but evil kills until 2 are left | Everyone reads that evil wins | Pass |

### 3.2 The exported game: `tools/check_export.sh`

| Test ID | Req | Case | Expected behaviour | Result |
| --- | --- | --- | --- | --- |
| E2E-EXP-01 | § | Export for Windows, Linux and the web, then start the Linux one (in CI) | No errors | Pass |
| E2E-EXP-02 | NET-03, NET-08 | Two exported Windows copies meet over the live room service, then the host closes | Both in the lobby; the other one becomes host | Pass |
| E2E-EXP-03 | NET-16 | A browser and a Windows copy meet, each hosting once | Both in the lobby; the browser takes over as host | Pass |
| E2E-EXP-04 | NET-16 | In the browser: music, copy and paste the code, reload | It plays; both work; the name and the last room are still there | Pass |
| E2E-EXP-05 | NET-16 | The tab of a player, then of the host, stands still for up to a minute | They stay in the room; the others wait for the host; everything goes on afterwards | Pass |
| E2E-EXP-06 | NET-03, NET-08 | By hand: Windows copies on two networks, without the relay, each hosting once; then the host closes the game | They meet; the other one becomes host | Pass |
| E2E-EXP-07 | LOB-07 | By hand: a game starts with people on two networks | Everyone sees their own role | Pass |
| E2E-EXP-08 | PLAY-05 to PLAY-13, NET-03 | Six Windows copies play a whole game with random roles over the live room service, each pressing only its own buttons | The same winner and roles on every screen, then the lobby | Pass |
| E2E-EXP-09 | PLAY-05 to PLAY-13, NET-16 | The same, with one of the players in a browser | The same | Pass |

Not run yet, by hand: two computers on different networks, one with the direct route blocked so it uses
the relay; and the web build together with the Windows build on two networks.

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

**Run 6: 2026-12-21**, branch `feat/info-form` @ `b7adff1` + these tests, same setup, after
`tell(form)` replaced `tell` and `tell_form`, and the Empath and Chef were added. Unit and
integration were run on their own.

| Layer | Scripts | Tests | Passing | Failing | Asserts |
| --- | ---: | ---: | ---: | ---: | ---: |
| Unit | 6 | 31 | 31 | 0 | 72/72 |
| Integration | 11 | 51 | 51 | 0 | 139/139 |
| **Total** | **17** | **82** | **82** | **0** | **211/211** |

**Run 7: 2026-12-22**, branch `feat/info-form` @ `a3e568c` + uncommitted Fortune Teller,
`execute`, Undertaker, Monk, Ravenkeeper, Virgin, Slayer and Soldier work, same setup. Full
suite in one run.

| Layer | Scripts | Tests | Passing | Failing | Asserts |
| --- | ---: | ---: | ---: | ---: | ---: |
| **Total** | **25** | **132** | **132** | **0** | **300/300** |

The first run failed 11 tests (D-5, D-6, D-7); all three are fixed.

**Run 8: 2026-12-22**, branch `feat/info-form` @ `46e6cb8` + uncommitted Mayor redirect, same
setup. Full suite in one run.

| Layer | Scripts | Tests | Passing | Failing | Asserts |
| --- | ---: | ---: | ---: | ---: | ---: |
| **Total** | **26** | **137** | **137** | **0** | **317/317** |

The first run failed IT-FT-02, IT-FT-03 and IT-FT-07 (D-3, D-4); both are fixed. The fixture
`RegisterAs` now works when dead, as the BotC Recluse and Spy do (see O-6).

**Run 9: 2026-12-24**, branch `feat/info-form` @ `c81cc08`, same setup, after the last Trouble Brewing
roles and the cases from the BotC wiki (§1.7, §2.22 to §2.31).

| Layer | Scripts | Tests | Passing | Pending | Failing |
| --- | ---: | ---: | ---: | ---: | ---: |
| Unit | 7 | 35 | 35 | 0 | 0 |
| Integration | 31 | 205 | 203 | 2 | 0 |
| **Total** | **38** | **240** | **238** | **2** | **0** |

**Run 10: 2026-12-24**, branch `feat/info-form` @ `50579da` + the fixes for D-8, D-9 and O-7 to O-9, same
setup.

| Layer | Scripts | Tests | Passing | Pending | Failing |
| --- | ---: | ---: | ---: | ---: | ---: |
| Unit | 7 | 35 | 35 | 0 | 0 |
| Integration | 31 | 207 | 207 | 0 | 0 |
| **Total** | **38** | **242** | **242** | **0** | **0** |

**Run 11: 2026-12-24**, branch `feat/info-form` @ `f927a61` + the fix for D-10 and pending tests for
what isn't built, same setup.

| Layer | Scripts | Tests | Passing | Pending | Failing |
| --- | ---: | ---: | ---: | ---: | ---: |
| Unit | 7 | 35 | 35 | 0 | 0 |
| Integration | 35 | 231 | 208 | 23 | 0 |
| E2E | 1 | 1 | 0 | 1 | 0 |
| **Total** | **43** | **267** | **243** | **24** | **0** |

**Mutation checks** (each change made, suite run, change reverted):

| Change | Caught by |
| --- | --- |
| `is_working` ignores POISONED | IT-ACT-01, IT-KILL-05, IT-REVEAL-03 |
| `GameManager.reset` doesn't stop listeners | IT-ABIL-02 |
| `OneOfForm` offers the receiver's own role | IT-FORM-05 |
| `OneOfForm` accepts false answers for a healthy player | IT-FORM-04 |
| `tell_form` goes through `tell` | IT-FORM-02 |
| `OneOfForm.is_true` accepts two matches (Run 6) | IT-FORM-06 |
| Pairs of neighbours wrap with two players (Run 6) | UT-SEAT-08 |
| `IdentityForm` offers the receiver's own role (Run 6) | IT-ID-04 |
| `OneOfForm.can_say_none` ignores the truth (Run 6) | Nothing, and nothing breaks: `is_valid` still checks the truth |
| Fortune Teller asks with `AlignmentReveal(true)` (Run 7) | IT-FT-01 |
| `execute` returns early for dead players and skips `kill` (Run 7) | IT-EXEC-01, IT-EXEC-02, IT-EXEC-04 |
| Undertaker listens to `player_executed` instead of deaths (Run 7) | IT-UND-02 |
| Undertaker counts any death, not just executions (Run 7) | IT-UND-03 |
| Undertaker never forgets the execution (Run 7) | IT-UND-05 |
| `RegisterAs` stops working when dead (Run 7) | IT-UND-04 |
| Monk `gives_info` returns true (Run 7) | IT-MONK-01 |
| `end_night` doesn't clear PROTECTED (Run 7) | IT-MONK-03 |
| Monk can pick themselves (Run 7) | IT-MONK-04 |
| POISONED cleared at dawn instead of when the night starts (Run 7) | IT-MONK-06 |
| Ravenkeeper wakes after any death, not only at night (Run 7) | IT-RAVEN-02 |
| Virgin checks the real team instead of what the nominator registers as (Run 7) | IT-VIRGIN-06 |
| Slayer's shot is never spent (Run 7) | IT-SLAYER-02, IT-SLAYER-03 |
| Slayer can shoot at night (Run 7) | IT-SLAYER-04 |
| A poisoned Slayer keeps the shot (Run 7) | IT-SLAYER-03 |
| Slayer checks the real team (Run 7) | IT-SLAYER-05 |
| `kill` checks the redirect before `prevented` (Run 8) | IT-MAYOR-10 |
| The redirect sets `alive` instead of calling `kill` (Run 8) | IT-MAYOR-06, IT-MAYOR-07 |
| Counting doesn't spend the last vote (Run 9) | IT-VOTES-01, IT-VOTES-05 |
| A hand can be raised twice (Run 9) | IT-VOTES-03 |
| A second win replaces the first (Run 9) | IT-COMBO-18 |
| The Slayer doesn't check `is_working` (Run 9) | IT-SLAYER-03, IT-COMBO-16 |
| The red herring looks like the Demon to everyone (Run 9) | IT-FT-02, IT-FT-03, IT-COMBO-03 |
| Becoming the Imp doesn't end the poison (Run 9) | IT-POISONER-06, IT-COMBO-11 |
| The Drunk's believed ability answers queries (Run 9) | IT-DRUNK-08, IT-COMBO-09 |
| The Imp acts after the Empath (Run 9) | UT-NIGHT-06 |

## 5. Defects and observations

### Defects

D-31 to D-75 come from the reviews of 2026-12-30, and from fixing what they found. Their tests are written
together with each fix, so they're "Not run" until then.

| # | Area | Defect | Test |
| --- | --- | --- | --- |
| D-1 | `constants/distribution.gd` | Resolved: RULE-03 in rules.md now uses the official BotC table, which the code already had. Open: keys are `String` while every other id is a `StringName`. | UT-DIST-03 |
| D-2 | `NightOrder.wake_list` | Resolved: dead players now wake when their real ability works when dead (§8); departed players never wake. Poison gating is in `Night.act` (`can_act`). | UT-NIGHT-05 |
| D-3 | `FortuneTellerAbility.modify` | Resolved: the guard is `seen != null or ...`, so every `ApparentRoleQuery` returns before the red herring is applied. Any other query (an `AttackQuery`) is null there, so `seen.viewer` is read on null: a Demon kill with a Fortune Teller in play errors. Should be `seen == null or ...`. | IT-FT-02, IT-FT-03 |
| D-4 | `YesNoInfo` | Resolved: didn't keep the picked players, so the message can't say who "yes" is about. Add `among`, like `CountInfo`, and pass it from `YesNoForm.to_info`. | IT-FT-07 |
| D-5 | `RavenkeeperAbility.act` | Resolved: doesn't check `_died_tonight`, so a living Ravenkeeper learns a character, and doesn't clear it, so they wake every night after dying. Return when it's false; set it false after telling. | IT-RAVEN-03, IT-RAVEN-04 |
| D-6 | `VirginAbility` | Resolved: `if GameManager.is_working(self.me): return` is inverted, so a healthy Virgin never executes and a poisoned or dead one does. Should be `if not ...`. | IT-VIRGIN-01, 03, 04, 06 to 09 |
| D-7 | `SoldierAbility.modify` | Resolved: `attack != null or attack.target == self.me` should use `and`. With `or`, every Demon attack on anyone is prevented, and any other query (all info) reads `.target` on null and errors. | IT-SOLDIER-02, IT-SOLDIER-05 |
| D-8 | `FortuneTellerAbility.modify`, `RecluseAbility.modify` | Resolved: abilities answer in seat order, so a Recluse sitting after the Fortune Teller replaced the red herring's "Demon" with their own answer. The red herring now uses `ApparentRoleQuery.lock_team`. | IT-REG-10 |
| D-9 | `PairForm` | Resolved: each player was asked once how they register, so a Recluse between two evil players counted for both pairs or neither. `PairForm` now asks for each pair. | IT-REG-11 |
| D-10 | `NightOrder.wake_list`, `GameManager.can_act` | Resolved: `works_when_dead()` is true so a dead Spy still registers, but it also decided who wakes. Waking now has its own function, `wakes()`. | IT-NIGHT-01, IT-ACT-02 |
| D-11 | `NightOrder.wake_list` | Resolved: a living Ravenkeeper woke every night, because every living player with a place in the night order did. `wakes()` now lets a role stay asleep. | IT-NIGHT-05, IT-NIGHT-10 |
| D-12 | `NightOrder.OTHER_NIGHTS` | Resolved: the Scarlet Woman woke every night with nothing to do. Removed; a new Imp is told when their role changes. | IT-NIGHT-11 |
| D-13 | `GameManager.reveal_role`, `ViewSender`, `PlayerToken` | Resolved: a player who became the Imp was revealed as the Imp, not as the role they started with (ST-15). `PlayerState` now keeps `starting_role`. | IT-END-09, IT-TABLE-13 |
| D-14 | `Requests` | Resolved: extra data in a nomination or claim made everyone read another target than the real one. Only what an action needs is kept now. | IT-REQ-15 |
| D-15 | `Requests` | Resolved: hands could be raised after the game was over, and sending the same hand again filled the history. | IT-REQ-16, IT-REQ-17 |
| D-16 | `History.add` | Resolved: "Wait for the Storyteller" told players that the Storyteller was being asked something secret. | IT-ASK-35 |
| D-17 | `Network`, `ViewSender` | Resolved: sleeping players got the room again after every step of the night, and could count them. | IT-VIEW-18 |
| D-18 | `ViewSender` | Resolved: the Drunk's card said "Drunk" if the game ended before the first night. | IT-VIEW-19 |
| D-19 | `ViewSender` | Resolved: "on the block" stayed after the Virgin's ability had used the execution. | IT-VIEW-20 |
| D-20 | `Network`, `ViewSender` | Resolved: a spectator who returned was sent nothing, and a player marked as gone returned with a player's secrets. | IT-CONN-22, IT-CONN-23 |
| D-21 | `History` | Resolved: after undoing a nomination and then the vote before it, hands from the later vote went up in the earlier one. Raising and lowering a hand in turns also filled the history. | IT-UNDO-21, IT-REQ-18 |
| D-22 | `GameAction.to_view` | Resolved: nonsense sent along with the Storyteller's own step caused an error on the host. | IT-REQ-19 |
| D-23 | `Network` | Resolved: a host who plays kept the timer of a game that was ended early. | IT-CONN-24 |
| D-24 | `Requests._pick` | Resolved: the pick of someone who was marked as gone still waited for the Storyteller. | IT-ASK-36 |
| D-25 | `ViewSender._log_news` | Resolved: an empty log was never sent, so someone who returned in a new game could still read the log of the last one. | IT-VIEW-21 |
| D-26 | `GameManager.depart` | Resolved: someone who was marked as gone while awake stayed awake, and choosing for them was always refused. | IT-ASK-36 |
| D-27 | `ViewSender._vote` | Resolved: the votes shown during a vote included players who had left, although their hands aren't counted. | IT-VIEW-22 |
| D-28 | `History.add` | Resolved: if the Imp left while the game was being prepared, the Storyteller was asked to allow an ending that had already happened. | IT-VIEW-19 |
| D-29 | `Requests._raise_hand` | Resolved: a hand raised or lowered as a vote closed could count in the next one. | IT-REQ-20, IT-DAY-UI-20 |
| D-30 | `Requests._random_roles` | Resolved: asking for random roles with fewer than 5 players did nothing, but wasn't refused. | IT-ROOM-15 |
| D-31 | `Network.join_room`, `MainMenu` | Resolved: typing the right code after a drop, instead of pressing Return, made a new person and overwrote the saved secret, so the seat was lost. | IT-CONN-25, IT-LOB-48 |
| D-32 | `Network._on_transport_failed` | Resolved: any wrong code made the game forget the room it could return to. | IT-CONN-26 |
| D-33 | `Main` | Resolved: "Leave the room" while reconnecting forgot the way back without asking. | IT-LOB-45 |
| D-34 | `Network._use` | Resolved: the identity for the room service was a hash of the secret that the host gets, so an earlier host with a changed game could take the room from the new one. | IT-CONN-27, IT-CONN-33 |
| D-35 | `Network._become_host`, `_receive_room` | Resolved: after a finished game, a new host, or someone who was away, was told that there was no winner. | IT-CONN-28, IT-CONN-29, IT-CONN-34 |
| D-36 | `Network._become_client` | Resolved: a host who was replaced saw the old game, and nothing they pressed worked until the new host answered. | IT-CONN-30 |
| D-37 | `Room.drop` | Resolved: a short drop in the lobby lost the seat, role and character. If the host's internet failed, it happened to everyone. | IT-CONN-31, IT-CONN-36 to 43 |
| D-38 | `Room.is_waiting`, `GameScreen` | Resolved: when the Storyteller left on purpose, everyone was told to wait for them. | IT-CONN-32 |
| D-39 | `Room.drop` | Resolved: a spectator who returned to a game got another character. | IT-LOB-46 |
| D-40 | `GameScreen._status` | Resolved: a player marked as gone who returned wasn't told that they were watching. | IT-LOB-47 |
| D-41 | `Night.tell_evil`, `EvilForm` | Resolved: if the Imp left during the setup questions, evil was told that the player who left was the Demon. | IT-DEPART-13, IT-DEPART-14 |
| D-42 | `IdentityForm` | Resolved: a Drunk who thought they were the Ravenkeeper and picked themself was told "Drunk". | IT-DRUNK-11, IT-ASK-UI-16 |
| D-43 | `GameManager.prepare` | Resolved: the Storyteller was asked setup questions for someone who left. | IT-SETUP-07 |
| D-44 | `GameManager._clear` | Resolved: players from earlier replays were never freed, so every undo and question used a little more memory. | IT-ABIL-03 |
| D-45 | `FortuneTellerAbility.prepare` | Resolved: a player who left could be the red herring. | IT-SETUP-08 |
| D-46 | `MonkAbility` | Resolved: the protection stayed when the Monk left. | IT-DEPART-12 |
| D-47 | `RavenkeeperAbility`, `UndertakerAbility` | Resolved: if the night ended before their turn, or they were skipped, they acted on it the next night. | IT-RAVEN-07, IT-UND-07 |
| D-48 | `WasherwomanAbility` | Resolved: as the only Townsfolk, they woke and were told nothing. | IT-ROLE-04 |
| D-49 | `ImpAbility` | Not a bug: if the Imp leaves at night before their turn, the Scarlet Woman attacks that same night. The rule was changed, because a quiet night would give away that the Demon left. | IT-SCARLET-09 |
| D-50 | `Day.close_vote` | Resolved: a nominee who left during their own vote could take the block, which saved whoever was on it, and last votes were spent on them. | IT-VOTES-06 to 09, IT-LOG-UI-10 |
| D-51 | `History.add` | Resolved: if someone left while the Storyteller was asked whether a step may end the game, the step could happen without a yes. | IT-ASK-37 |
| D-52 | `History.undo` | Resolved: if someone leaving ended the game, undo removed steps but couldn't bring the game back. | IT-UNDO-22, IT-UNDO-27 |
| D-53 | `History.EYE_CATCHING` | Resolved: undoing a closed vote gave no warning, although everyone saw the result. | IT-UNDO-23 |
| D-54 | `History._forget_last_hand` | Resolved: the order of the voters could change after a question or an undo. Who voted stayed right. | IT-UNDO-24 |
| D-55 | `WebRtcTransport._on_welcomed` | Resolved: every retry reset the time limit, so someone who couldn't reach the host was never told. | IT-LINK-07 |
| D-56 | `RoomService`, `WebRtcTransport` | Resolved: if the service had closed the room meanwhile, the host wasn't told that nobody could return. | IT-LINK-08, IT-LOB-52 |
| D-57 | `RoomService._on_closed` | Resolved: when someone connected twice, the older copy got a vague message, and an older host went on hosting an empty room. | E2E-NET-08, E2E-NET-09 |
| D-58 | `DayWording`, `QuestionPanel` | Resolved: during a vote, a waiting claim hid the votes, and other events weren't shown. | IT-DAY-UI-21 |
| D-59 | `PlayerPanel._follow_deed` | Resolved: "The Storyteller sent it back", although the nominee had left. | IT-DAY-UI-22 |
| D-60 | `keeper.js`, `room.js` | Open: a host in a hidden browser tab is replaced when someone joins or returns after 45 seconds, which ends the game (NET-16). | After a trial, see the roadmap |
| D-61 | `keeper.js` | Open: a host who leaves can hand the room to someone who is already gone. | UT-ROOM-23 |
| D-62 | `room.js`, `worker.js` | Open: one person can take every place, or open connections without end. | UT-ROOM-24, UT-ROOM-25 |
| D-63 | `room.js` | Open: a room with only silent people never closes. | UT-ROOM-26 |
| D-64 | `keeper.js`, `worker.js`, `room.js`, `RoomService` | Open: a refused join can skip the wait for a new host, `/join/%` and an introduction without data cause errors, and a 27th person can fit. | UT-ROOM-27 to 30 |
| D-65 | `keeper.js`, `worker.js` | Open: only with the relay on, someone who quits while joining stays behind, and a relay that doesn't answer blocks everyone. | UT-ROOM-31, UT-ROOM-32 |
| D-66 | `Network._become_host` | Resolved: if the new host was away too when someone won, whoever was away was told that there was no winner. | IT-CONN-35, 45 |
| D-67 | `GameScreen` | Resolved: if the Storyteller was away after someone won, the host was asked to end the game without a winner. | IT-LOB-50 |
| D-68 | `Requests._give_storyteller` | Resolved: the host accepted giving the Storyteller to someone who is away. Only the button was disabled. | IT-CONN-41 |
| D-69 | `Network._receive_room` | Resolved: a Storyteller who dropped in the lobby returned as a player, and still saw the roles they had dealt. | IT-CONN-44 |
| D-70 | `Room.take_over` | Resolved: a host who was replaced got another character when they returned, and roles stayed given out if the same host reopened the room. | IT-CONN-14, IT-ROOM-16 |
| D-71 | `GameScreen` | Resolved: the question about ending the game stayed open after the Storyteller had returned. | IT-LOB-51 |
| D-72 | `History.undo` | Resolved: undoing the start of the game after someone had left could leave it without a question and without a way to start. | IT-UNDO-25 |
| D-73 | `Wording` | Resolved: a Demon without Minions read "Your Minions are ." | IT-WORD-01 |
| D-74 | `History.undo` | Resolved: undoing a step could end the game for good, if someone who had left since was the Demon again without it. | IT-UNDO-26 |
| D-75 | `room.js`, `RoomService` | Open: when someone opens a second copy just as the older copy's line to the service drops, the older copy's next try counts as the newest and throws the second copy out (NET-11). | UT-ROOM-33 |

### Observations

| # | Area | Observation | Suggested action |
| --- | --- | --- | --- |
| O-1 | `Seating.living_neighbours` | Resolved: a player who isn't in the list now gets `[]`. | Covered by UT-SEAT-06. |
| O-3 | Roles | Resolved: rules.md now uses the BotC names and rules, like the code. The roster draft was dropped. | None. |
| O-4 | Poisoned info | Resolved: a poisoned Librarian can be told a pair or "zero" either way. False roles still only come from the script. | Covered by IT-LIB-06 and IT-LIB-07. |
| O-5 | `WinCheck` | Checks `role.team == DEMON` on the real role, so a new Imp (Scarlet Woman, or a Minion after the Imp kills themselves) is picked up automatically, but registering as the Demon isn't. That's correct for win checks. | None. |
| O-6 | Registering when dead | Resolved: the Recluse and Spy return true from `works_when_dead()`. | Covered by IT-RECLUSE-02 and IT-SPY-08. |
| O-7 | Picking dead players | Resolved: the Monk and Slayer may pick a dead player, as on the wiki. Nothing happens. | Covered by IT-MONK-04 and IT-COMBO-17. |
| O-8 | `MayorAbility` | Resolved: the Storyteller may redirect the death to a dead player, as on the wiki, so nobody dies. | Covered by IT-MAYOR-13. |
| O-9 | `ImpAbility` | Resolved: a Mayor redirect onto the Imp counts as their own attack, so a Minion takes over. The wiki pages checked don't cover this; otherwise the Storyteller's choice could win the game for good. | Covered by IT-IMP-10. |
| O-10 | `Room.take_over` | Resolved: roles stayed given out if the same host reopened the room (D-70). | Covered by IT-ROOM-16. |
| O-11 | `WebRtcTransport` | Not confirmed: 5 seconds for each attempt may be too short on a slow connection or through the relay. | Time a friend who joins on mobile data. Over 3 seconds is too close. |
| O-12 | `RoomService` | Not confirmed: the host doesn't notice when the service stops answering, so changing networks may cost them the room. | Move the host from Wi-Fi to a hotspot during a game. |
| O-13 | `SavedRoom` | Not confirmed: in the browser, the way back may be lost if the tab closes right after joining. | Join, close the tab at once, and look for Return. |
| O-14 | `Network._take_news` | After someone returns, `info_received` can repeat what they already knew. Nothing uses it yet. | Fix it before anything does. |
| O-15 | Room service | Nothing limits how many rooms or messages one person sends, room codes are probably in Cloudflare's logs, and passes for the relay aren't renewed during a long game. | Look at it before the relay is turned on. |

### Not covered yet

The checks by hand in §3.1 need the room service online. Movement and voice in
requirements.md have no cases yet.
