# BotCh: Game Rules

Status: **v0.2**. This is the source of truth for game rules. Change it through a PR,
and give every new rule an ID so issues and tests can reference it (e.g. `RULE-12`).

BotCh plays **Trouble Brewing**, the first edition of Blood on the Clocktower (BotC), with its
official rules and character names. Where this document is silent or wrong, follow the
[BotC wiki](https://wiki.bloodontheclocktower.com/Trouble_Brewing) and fix it here. The few rules
that are BotCh's own are listed in section 10.

System requirements (networking, Storyteller tools, movement, voice) live in
[requirements.md](requirements.md).

---

## 1. Overview

BotCh is a social-deduction game for **5–15 players** plus one **Storyteller**.
Each player secretly belongs to a team:

| Team | Side | Summary |
| --- | --- | --- |
| **Townsfolk** | Good | Players with helpful abilities. |
| **Outsiders** | Good | Good players whose abilities cause trouble for their own side. |
| **Minions** | Evil | Helpers of the Demon. |
| **Demon** | Evil | Kills at night. There is exactly one, the Imp. |

Good wins by killing the Demon. Evil wins when only two players are left alive.

---

## 2. Glossary

| Term | Meaning |
| --- | --- |
| Player | Someone seated in the game with a role. The Storyteller is not a player. |
| Role | A character with a name, a team and an ability. BotC calls it a character. |
| Alignment | Good or evil. |
| Living / dead | Dead players stay in the game, can talk, and keep one **last vote** (BotC's vote token, or ghost vote). |
| Departed | A player who left the game for good (see `RULE-40`). |
| Register as | What an ability "sees". Usually a player's real role and alignment, but the Recluse and the Spy may differ (`RULE-63`). |
| Poisoned | The player's ability has no effect, and any information they get may be false (`RULE-61`). |
| Drunk | An Outsider who thinks they are a Townsfolk (`RULE-08`). |
| Shown role | The role a player thinks they have. The same as their real role, except for the Drunk. |
| Red herring | The good player who registers as the Demon to the Fortune Teller (`RULE-09`). |
| Bluffs | The 3 good roles not in play that the Demon learns on the first night (`RULE-10`). |
| Master | The player the Butler chose tonight. |
| Bag | The set of roles the Storyteller prepares for a game. |
| Grimoire | The Storyteller's private view of every role, status and night action. The Spy sees it too. |

---

## 3. Setup

| ID | Rule |
| --- | --- |
| RULE-01 | A game needs **at least 5 and at most 15 players**. The Storyteller does not count. The game cannot start outside this range. |
| RULE-02 | The Storyteller prepares a **bag** with exactly one role per player, matching the distribution table (`RULE-03`). |
| RULE-03 | Team counts by player count follow the official table below. |
| RULE-04 | **No role appears twice** in the bag. A bag with a duplicate role cannot be confirmed. |
| RULE-05 | The **Storyteller seats the players and gives out the roles**. They may choose who gets each role, deal the chosen roles to random players, or start from a completely random legal game, and change anything until the game starts. Then each player privately sees their own role. |
| RULE-06 | The bag always has exactly 1 Demon. |
| RULE-07 | **Setup modifiers.** Some roles change the team counts while they are in play. In Trouble Brewing that's only the Baron: −2 Townsfolk, +2 Outsiders. The bag is checked against the table *after* modifiers are applied. |
| RULE-08 | **The Drunk.** The Drunk counts as an Outsider, but they are shown a Townsfolk role that is not in play, picked by the Storyteller. They are never told they are the Drunk: if they would learn their own role, such as a Drunk "Ravenkeeper" who picks themself, they are shown the role they think they have. Abilities still see the real role (the Drunk, an Outsider). |
| RULE-09 | **Red herring.** If the Fortune Teller is in play, the Storyteller picks one good player as their red herring. It may be the Fortune Teller. It stays the same all game. |

### Distribution table (`RULE-03`)

| Players | Townsfolk | Outsiders | Minions | Demon |
| ---: | ---: | ---: | ---: | ---: |
| 5 | 3 | 0 | 1 | 1 |
| 6 | 3 | 1 | 1 | 1 |
| 7 | 5 | 0 | 1 | 1 |
| 8 | 5 | 1 | 1 | 1 |
| 9 | 5 | 2 | 1 | 1 |
| 10 | 7 | 0 | 2 | 1 |
| 11 | 7 | 1 | 2 | 1 |
| 12 | 7 | 2 | 2 | 1 |
| 13 | 9 | 0 | 3 | 1 |
| 14 | 9 | 1 | 3 | 1 |
| 15 | 9 | 2 | 3 | 1 |

Each row adds up to the player count. Trouble Brewing has enough roles for every row, including
the Baron's extra Outsiders: 13 Townsfolk (up to 9 needed), 4 Outsiders (up to 4), 4 Minions
(up to 3) and 1 Demon.

---

## 4. Game flow

```
Lobby → Setup → First Night → Day → Dusk → Night → Day → … → Game Over
```

| ID | Rule |
| --- | --- |
| RULE-10 | **First night.** If the game started with 7 or more players, the evil players learn each other: the Minions learn who the Demon and the other Minions are, and the Demon learns who the Minions are. The Demon also learns **3 good roles that are not in play**, to bluff as. Someone who has left by then isn't named, as leaving doesn't reveal their role (`RULE-40`), and their role still counts as in play. First-night abilities then resolve in night order (section 8). The Demon does not kill on the first night. |
| RULE-11 | **Day.** Players move around, talk and make nominations (section 5). There is at most **one execution** per day, and there may be none. |
| RULE-12 | **Night.** Each player is alone in their own house. They can move and talk inside it, but can't go out, and nobody hears them except a Storyteller who is there. The Storyteller wakes roles one at a time in night order. Deaths caused at night are announced at dawn, without saying how or why. |
| RULE-13 | **Talks, Discussion, Nominations and Voting** have a **timer**. Nights take as long as they need, and dawn, the execution and dusk are short, so those have none. The timer never advances the phase by itself. When it runs out, everyone is told time is up, and the **Storyteller advances the phase** when ready. The Storyteller may also advance at any time before the timer ends. |
| RULE-14 | Win conditions (section 6) are checked after every death, whenever a player departs and at the end of every day. The game ends as soon as one is met. |
| RULE-15 | **Small games.** If the game started with 5 or 6 players, the Minion and the Demon do not learn each other, and the Demon gets no bluffs. |
| RULE-16 | **Dusk.** When the day is over, players walk home. They can still talk, but not nominate, vote or claim a day ability. The night can't start while someone is outside; the Storyteller can bring everyone home at once. If the day ended the game, there is no dusk. |

---

## 5. Nominations, voting and execution

| ID | Rule |
| --- | --- |
| RULE-20 | During the day, after the Storyteller opens nominations, any **living** player may nominate any player (living or dead), including themselves. |
| RULE-21 | Each player may **make** at most one nomination per day, and each player may **receive** at most one nomination per day. |
| RULE-22 | After a nomination, players vote by raising their hand. Living players may vote on every nomination. |
| RULE-23 | Each dead player has **one last vote** for the rest of the game. It is spent when a vote is counted with their hand up. |
| RULE-24 | A nominee is **on the block** (about to be executed) if their votes are at least **half the living players, rounded up**, *and* strictly more than any earlier nomination that day. |
| RULE-25 | If a later nomination **ties** the one on the block, nobody is on the block. A later nomination must still beat that count. |
| RULE-26 | When the Storyteller closes the day, the player on the block (if any) is **executed** and dies. Then the game moves to dusk (`RULE-16`). Executing a dead player is allowed: nobody dies, but it is still the day's execution. |
| RULE-27 | Votes and their counts are public. Voters are always listed in seat order. |

---

## 6. Winning

| ID | Rule |
| --- | --- |
| RULE-30 | **Good wins** when the Demon is dead (or departed, see `RULE-40`) and nobody has taken over as the Demon. The Scarlet Woman and the Imp's own ability can pass the role on, and that happens before the win check. If the Demon departs, only the Scarlet Woman can take over. |
| RULE-31 | **Evil wins** when only **2 living players** remain and one of them is the Demon. |
| RULE-32 | If both a good and an evil win condition are met by the same event, **good wins**. |
| RULE-33 | **Win conditions on roles.** The Saint and the Mayor have their own (section 7). They are checked before `RULE-30` and `RULE-31`, and don't apply while that player is poisoned. |
| RULE-40 | **Leaving.** A player whose **connection drops** mid-game is still in the game: they count as alive, can be nominated and chosen, and a raised hand stays up. Their seat is held until they return or the Storyteller marks them as gone. A player who is marked as gone, or who chooses to leave, becomes **Departed**: they count as dead for win checks and their role is not revealed. It isn't a death, so abilities don't react to it, except that the Scarlet Woman takes over from a departing Demon as if they had died. What their ability was still doing ends at once, such as the Poisoner's poison or the Monk's protection. If a nominee becomes Departed while their vote is open, that vote doesn't count: the block and the count to beat stay as they were, and no last votes are spent. The nominator has still used their nomination. Win conditions are re-checked immediately. If they come back after that, they join as a spectator and do not take their seat back. |
| RULE-41 | The Storyteller may also **end the game manually** and declare a winner (e.g. too many players left). |

---

## 7. Roles

"Each night" means every night including the first; "each night\*" means every night
**except the first**. A player who has departed can never be chosen.

### How abilities work

| ID | Rule |
| --- | --- |
| RULE-60 | A dead player has **no ability**, unless it says otherwise (the Ravenkeeper on the night they die; the Recluse and the Spy still register). |
| RULE-61 | A **poisoned** player's ability has no effect, and any information they get may be false. The Drunk is treated the same way, all game. Neither is told: they still wake and choose as usual. |
| RULE-62 | A once-per-game ability used while poisoned is **still spent**. |
| RULE-63 | When an ability checks the Recluse or the Spy, the Storyteller chooses what they **register as**, each time. It doesn't change their real role or give them its ability. |
| RULE-64 | Dead players may be chosen by any ability that chooses a player. Where that makes no sense, nothing happens. |

### Townsfolk (good)

| Role | Ability |
| --- | --- |
| **Washerwoman** | First night only: you are shown 2 players and a Townsfolk role. One of them has that role. If there are no other Townsfolk in play, you learn that instead. |
| **Librarian** | First night only: you are shown 2 players and an Outsider role. One of them has that role. If there are no Outsiders in play, you learn that instead. |
| **Investigator** | First night only: you are shown 2 players and a Minion role. One of them has that role. If nobody registers as a Minion, such as when the only one is a Spy who registers as good (`RULE-63`), you learn that there are none. |
| **Chef** | First night only: you learn how many pairs of evil players sit next to each other. |
| **Empath** | Each night, you learn how many of your 2 closest living neighbours are evil (0–2). |
| **Fortune Teller** | Each night, choose 2 different players, yourself included if you like. You learn whether either is the Demon. Your red herring (`RULE-09`) counts as the Demon to you. |
| **Undertaker** | Each night\*, you learn the role of the player who died by execution today, if any. |
| **Monk** | Each night\*, choose another player. The Demon can't kill them tonight. |
| **Ravenkeeper** | If you die at night, you wake that night and choose a player. You learn their role. |
| **Virgin** | The first time you are nominated, if the nominator is a Townsfolk, they are executed immediately. That is the day's execution, so nominations end. The first nomination uses this up, whoever made it. |
| **Slayer** | Once per game, during the day, publicly choose a player. If they are the Demon, they die. |
| **Soldier** | The Demon can't kill you. |
| **Mayor** | If only 3 players are alive at the end of a day with no execution, good wins. If you would die at night, the Storyteller may have another player die instead. Choosing a dead or protected player means nobody dies. |

### Outsiders (good)

| Role | Ability |
| --- | --- |
| **Butler** | Each night, choose another player as your Master. Tomorrow you may only vote if they are voting too. The game doesn't enforce this: it's up to the Butler, who gets a reminder on screen. |
| **Drunk** | You don't know you are the Drunk. You think you are a Townsfolk (`RULE-08`), but your ability does nothing and what you learn may be false (`RULE-61`). |
| **Recluse** | You might register as evil, and as a Minion or the Demon, even when dead (`RULE-63`). |
| **Saint** | If you die by execution, evil wins. |

### Minions (evil)

| Role | Ability |
| --- | --- |
| **Poisoner** | Each night, choose a player. They are poisoned tonight and tomorrow. It ends early if you die or stop being the Poisoner. |
| **Spy** | Each night, you see the Grimoire. You might register as good, and as a Townsfolk or an Outsider, even when dead (`RULE-63`). |
| **Scarlet Woman** | If the Demon dies or departs while 5 or more players are alive (counting the Demon), you become the Demon. If the Demon departs at night before their turn, you attack that same night, so a quiet night doesn't give away who the Demon was. If they already had their turn, you attack from the next night. |
| **Baron** | *Setup:* 2 more Outsiders are in play, each replacing a Townsfolk (`RULE-07`). |

### Demon (evil)

| Role | Ability |
| --- | --- |
| **Imp** | Each night\*, choose a player: they die. If you kill yourself this way, a living Minion becomes the Imp. The Scarlet Woman comes first if their ability applies; otherwise the Storyteller picks. The new Imp is told right away, but doesn't attack until the next night, as you used tonight's attack on yourself. |

---

## 8. Night order

Roles wake in this order. Roles not in play or with nothing to do are skipped, and so are dead
players, except a Ravenkeeper who died tonight. The Drunk wakes at the position of their **shown**
role. The order in code is `src/rules/night_order.gd`.

**First night:** Minions learn the Demon → Demon learns the Minions and 3 bluffs → Poisoner → Spy → Washerwoman → Librarian → Investigator → Chef → Empath → Fortune Teller → Butler

**Other nights:** Poisoner → Monk → Spy → Imp → Ravenkeeper (if they died tonight) → Undertaker → Empath → Fortune Teller → Butler

---

## 9. Storyteller discretion

| ID | Rule |
| --- | --- |
| RULE-50 | Whenever information "may be false" or a role "might register as" something, the Storyteller chooses. Otherwise, information must be true. |
| RULE-51 | The Storyteller should keep the game fair and close. Grimoire notes are private and never shown to players. The Spy sees the Grimoire's roles and statuses, not the notes. |
| RULE-52 | The Storyteller resolves any rules question not covered here, and the answer is added to this document afterwards. |

---

## 10. Where BotCh differs from BotC

Most of these exist because BotC is played around a table:

- **Departed players** (`RULE-40`). They are skipped when finding neighbours, and can't be chosen. If the Demon departs, the
  Scarlet Woman takes over, so a lost connection doesn't have to end the game. Whoever leaves before the first
  night isn't named to evil, and their role can't be a bluff (`RULE-10`).
- **The Storyteller may choose who gets each role** (`RULE-05`). In BotC, players draw a token without
  anyone choosing it. Dealing the chosen roles at random works the same way.
- **Timers** (`RULE-13`).
- **Movement and voice** ([requirements.md](requirements.md) §4–5), including walking
  home at dusk (`RULE-16`) and staying there at night (`RULE-12`).
- **Mayor's death passed to the Imp.** It counts as the Imp killing themselves, so a Minion takes
  over. The wiki doesn't settle this.

Travellers and Fabled are not part of BotCh.
