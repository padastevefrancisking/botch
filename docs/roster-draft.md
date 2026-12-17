# Roster draft (for rules.md §7–8)

Status: **proposal**. Copy what you want into `rules.md`, then delete this file.

The current roster in `rules.md` is kept as the base. This draft adds original roles for
kinds of play the base doesn't have yet. The kinds come from common social-deduction design;
the names, wording and twists are botch's own.

Column "Pattern" says how the role would be built in the v2 style (`botch-samples-v2`):

| Pattern | Meaning |
| --- | --- |
| night act | `target_count` > 0, `act()` runs in `GameManager.run_night` |
| info | `gives_info = true`, calls `GameManager.tell(XInfo.measure(...))` (hexed means may be false) |
| query | `modify()` changes an `AttackQuery` / `ApparentRoleQuery` / `VoteQuery` |
| signal | `connect_signals()` listens to an `EventBus` signal |
| day action | a player-triggered call during the day (new: needs a `GameManager.use_day_ability()` entry point) |
| setup | changes the bag before the game starts |

---

## 1. What the base roster already covers

| Kind of play | Covered by |
| --- | --- |
| Neighbour-based evil count | Lamplighter |
| Team / alignment comparison | Scales, Gravedigger |
| Count of a team in play | Archivist |
| Protection | Warden, Sentinel |
| Learn on death | Oracle |
| Public once-per-game reveal | Bell-ringer, Duelist |
| Vote power | Elder, Debtor, Saboteur |
| Execution control | Judge, Martyr |
| Revive | Mender |
| Misregistration | Lookalike, Mimic |
| False self-knowledge | Sleepwalker |
| Ability blocking + false info | Hexer |
| Setup change | Patron |
| Movement / voice | Eavesdropper |

## 2. Gaps and proposed new roles

| Gap | New role | Team |
| --- | --- | --- |
| "One of these players is role X" (pinpoint info) | **Notary** | Village |
| Whole-circle seating info | **Cartographer** | Village |
| Fiend-finder with a built-in false lead | **Diviner** | Village |
| Nomination that reveals something | **Herald** | Village |
| Endgame role for the final 3 | **Last Lamp** | Village |
| Good-side liability when executed | **Innocent** | Stray |
| Evil succession when the Fiend dies | **Vessel** | Cultist |
| Evil player who sees hidden information | **Clerk** | Cultist |
| Fiend changes body mid-game | **Possession** (Fiend ability) | Fiend |

---

## 3. New role text

### Village (good)

| Role | Ability | Pattern |
| --- | --- | --- |
| **Notary** | First night only, you are shown **one role that is in play** (not the Fiend) and **three players**. Exactly one of them has that role. | info |
| **Cartographer** | First night only, you learn the length of the **longest unbroken run of good players** around the circle (dead players count, Departed players are skipped). | info |
| **Diviner** | Each night\*, choose three players. You learn whether the Fiend is among them. One good player, picked by the Storyteller at setup, is your **decoy**: they always count as the Fiend to you. | night act + info |
| **Herald** | The first time you are nominated, if your nominator is evil, the Storyteller announces "**the horn sounds**" before voting. Nothing else happens. | signal (`nomination_made`) |
| **Last Lamp** | If you are alive when only **3 players** are alive, once that day you may name a player. If they are the Fiend, they die. If not, **you** die. | day action |

### Strays (good)

| Role | Ability | Pattern |
| --- | --- | --- |
| **Innocent** | If you are executed, the Fiend chooses **two** players the next night (as if no one died to their attack). | signal (`player_executed`) |

### Cultists (evil)

| Role | Ability | Pattern |
| --- | --- | --- |
| **Vessel** | If the Fiend dies **at night** (not by execution or departure) while 4 or more players are alive, you become the Fiend instead. The game continues. | signal (`player_died`) |
| **Clerk** | Each night\*, choose a living player. You learn the **role they were shown** and whether they are hexed. | night act + info |

### Fiend (evil)

Add this sentence to the Fiend's ability:

> **Possession.** Once per game, instead of attacking, you may choose a living Cultist. You and that Cultist **swap roles**. Both of you stay alive and learn your new role at dawn. Nobody else is told.

Pattern: night act (a second kind of pick for the Fiend, handled in `run_night`).

---

## 4. Rule changes the new roles need

| Change | Why |
| --- | --- |
| Glossary: add **Decoy** (a good player who counts as the Fiend to the Diviner). | Diviner |
| RULE-14 already re-checks wins after every death; add "**after a role change**" too. | Vessel, Possession |
| RULE-30: good wins when the Fiend dies **and no Vessel takes over**. | Vessel |
| Night order (below). | All new night roles |
| RULE-03 footnote: update the role counts (see §6). | More roles per team |

## 5. Night order with the new roles

**First night:** evil players learn each other → Fiend learns 3 not-in-play roles → Hexer → Mimic → Archivist → Notary → Cartographer → Lamplighter → Scales

**Other nights:** Hexer → Mimic → Clerk → Warden → Fiend (attack *or* Possession) → Vessel (if the Fiend died tonight) → Mender → Gravedigger → Lamplighter → Scales → Diviner → Tracker → Oracle (if they died tonight)

Reasons for the spots:
- Clerk wakes after the Hexer so it sees tonight's hex.
- Vessel resolves right after the Fiend, so a new Fiend exists before dawn's win check.
- Diviner wakes late, after Possession, so it sees who the Fiend is *now*.

## 6. Counts

| Team | Base | + New | Total | Most needed (15 players) |
| --- | ---: | ---: | ---: | ---: |
| Village | 13 | 5 | 18 | 9 |
| Strays | 4 | 1 | 5 | 3 (with Patron) |
| Cultists | 5 | 2 | 7 | 3 |
| Fiend | 1 | 0 | 1 | 1 |

That's a lot of Village roles. If you'd rather keep the list near the base size, these are
the ones I'd cut first, because another role already covers their kind of play:

- **Tracker** (Clerk and Diviner already give night-action info).
- **Bell-ringer** (overlaps Archivist and Duelist as a public count/reveal).
- **Last Lamp** (Duelist already gives a "guess the evil one" gamble).

## 7. Suggested first set to implement

One role per new pattern, so the refactor proves each mechanism once:

1. **Notary**: first-night info with a choice of 3 players.
2. **Diviner**: decoy chosen at setup and stored on the ability copy.
3. **Herald**: needs the new `EventBus.nomination_made` signal.
4. **Innocent**: changes the Fiend's next-night pick count through a signal.
5. **Vessel**: role change at runtime (`player.role` / `player.ability` swap + win check).
