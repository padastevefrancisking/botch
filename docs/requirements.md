# BotCh: System Requirements

Status: **v0.3**. Covers everything outside the game rules: networking, the lobby,
the Storyteller's tools, movement and proximity voice. The game rules are in [rules.md](rules.md).

Each requirement has an ID. Reference it in issues, branch names and test names
(e.g. `test_net_05_late_joiner_spectates`). The **Acceptance** lines are written as
given/when/then so they can become tests directly.

---

## 1. Networking (NET)

| ID | Requirement |
| --- | --- |
| NET-01 | One player **hosts** a room. Everyone else joins it with a **room code**. |
| NET-02 | A room code is short (6 characters, letters and digits, no look-alikes: `0/O` or `1/I/L`) and unique among open rooms. |
| NET-03 | Connections are **peer-to-peer** over WebRTC. Everyone connects to the host's game, which is the authority for game state (host-authoritative). |
| NET-04 | The host's copy of the game decides every rules outcome. Clients send requests (move, nominate, vote, use ability), and the host accepts or refuses them. The host knows who sent a request from the connection it came through, never from what the request says. |
| NET-05 | A person who joins a room **after the game has started** joins as a **spectator**. Spectators only receive what everyone may know. |
| NET-06 | When a player's **connection drops mid-game**, their seat is held and everyone sees that they are reconnecting. They become Departed when the Storyteller marks them as gone, or at once if they choose to leave (`RULE-40`). |
| NET-07 | A client only ever receives information that player is allowed to know. Other players' roles, night actions and Grimoire notes are never sent to them, unless an ability shows it (e.g. the Spy sees the Grimoire). Only the Storyteller receives everything. |
| NET-08 | The **room outlives its host**. When the host leaves, or their connection has been gone for **45 seconds**, the earliest person to have joined who is still connected becomes the host, and the code stays the same. In the lobby everyone keeps their spot, and has **one minute** to find the new host, but roles already given out are cleared. A game in progress **ends with no winner**, and everyone returns to the lobby and is told why. If the old host comes back, they join as an ordinary person. This also happens if the host opens the game a second time and returns there. |
| NET-09 | Room size: up to 15 players, or fewer if the Storyteller wants (`LOB-08`), + 1 Storyteller + spectators (spectator limit: 10, adjustable). When every seat is taken, the next person joins as a spectator. |
| NET-10 | Everyone in a room runs the **same version** of the game. Anyone else is refused, with the reason. |
| NET-11 | A person whose connection dropped can **return as themselves**, even after restarting the game, using a secret saved on their computer. The room service knows them by a **second secret**, which the host never gets, so a host can't take someone's place there. They get back what they already knew: their role, their private info and the public log. A player marked as gone returns as a spectator. In the **lobby**, their seat, role and character are held for **one minute**, also if they were away when a game ended. Only the Storyteller's spot is empty at once (`LOB-02`): they are held as a player, or as a spectator if no seat is free. While the game tries to reconnect, they can go **back to the menu** without giving up their seat, and return from there (`MENU-01`). If they type the room's code instead, the menu asks whether to **return as themselves** or join as someone new, because another copy of the game on the same computer may be that person. A wrong code doesn't take away the way back. If they return in a second copy, **the newest copy takes over**, and the older one goes back to the menu and is told why. |
| NET-12 | Everyone has a **name**. An empty one is refused, and a second "Ana" becomes "Ana (2)". |
| NET-13 | If the **Storyteller's connection drops** while the host is still there, the game pauses: the timer stops and requests are refused. The host can wait, or end the game with no winner. If the Storyteller **leaves on purpose**, nobody is told to wait, as they can't return as the Storyteller: the host can end the game. |
| NET-14 | If the **room service** goes down, a game in progress goes on. Nobody can join or return until it's back. If nobody in the room could reach it for a minute, it has closed the room (`NET-15`): the game still goes on, but nobody can join or return any more, and the host is told. |
| NET-15 | A room closes **one minute** after the last person is gone. |
| NET-16 | The game also runs **in a browser**, together with the Windows version in one room. A browser pauses a game in a hidden tab, so everyone waits while the host's tab is hidden. A host in a browser is told so. A player in a hidden tab catches up when they come back. |

**Acceptance**
- Given a room is open, when a player enters its code, then they join the lobby.
- Given an invalid or closed code, when a player enters it, then they see "Room not found" and stay on the join screen.
- Given a full room, when another person joins, then they see "Room is full".
- Given the host leaves the lobby, then the next person in join order is the host and the code still works.
- Given the host leaves mid-game, then everyone is in the lobby with a new host and knows why.
- Given a game in progress, when a new player joins, then they are a spectator and are not seated.
- Given a game in progress, when a player's connection drops, then they are still in the game and their seat is held.
- Given a player's connection dropped, when they return, then they have the same seat, role and private info.
- Given a player's connection dropped, when the Storyteller marks them as gone, then they are Departed and win conditions are checked.
- Given the Demon leaves while the Scarlet Woman can take over, then the Scarlet Woman becomes the Demon and the game goes on (`RULE-40`).
- Given any client except the Storyteller's, when it receives game state, then it contains no role of any other living player (except evil players learning each other, `RULE-10`, and what an ability shows, such as the Spy's).

**How people connect:** a small **room service** on Cloudflare maps a code to a room, keeps the join
order and introduces people to the host. It never sees names, roles or anything about the game. Most
people then connect directly to the host. If a router blocks that, their traffic goes through a relay
(TURN). It's made for Windows, Linux and the web build.
The game only knows the `Transport` class, so another method can replace this one.

**Known limit:** the host's computer knows every role, so a host who also plays could read them with a
modified game. Only a server that isn't a player's computer would prevent that. The lobby warns
everyone instead (`LOB-02`).

**Known limit:** every host gets the secret that proves who you are to the next host (`NET-11`). So someone
who was the host, with a modified game, could join a later game in the same room as you, and see your role.

---

## 2. Lobby and setup (LOB)

| ID | Requirement |
| --- | --- |
| LOB-01 | The lobby shows the room code, seated players, the Storyteller and spectators. |
| LOB-02 | The person who creates the room is the **host** and the **Storyteller**. The Storyteller is not a player. In the lobby, the host or the Storyteller can hand the Storyteller role to another person, and the two **swap places**: the old Storyteller gets that person's seat, or watches if they were watching. The host stays the host, and while they play, everyone is warned that the host's computer knows every role. Whenever the Storyteller changes or steps down, the roles are **taken back**. If the Storyteller leaves the lobby or loses their connection there, the spot is empty and the game can't start until the host gives it to someone. It can't be given to someone who is away. |
| LOB-03 | The Start button is disabled while there are fewer than **5** or more than **15** players, with a message saying why (`RULE-01`). It also waits for players and a Storyteller who are reconnecting, but not for spectators. |
| LOB-04 | The Storyteller seats the players, by dragging them or one place at a time with buttons, and gives each one a role from a list by team. Players can't change the order. The UI shows the required team counts for the current player count (`RULE-03`). They update at once when a player joins or leaves, or when a setup modifier such as the Baron is given out or taken back (`RULE-07`). The game can't start until they match. |
| LOB-05 | No two players can have the same role (`RULE-04`). Giving a player a role that someone else has swaps the two. |
| LOB-06 | The Storyteller can also deal the chosen roles to random players, or fill every seat with a random legal game, and then change it (`RULE-05`). It asks "Are you sure?" before a random game replaces roles they picked themselves. |
| LOB-07 | When the game starts, each player privately sees their role card. The Drunk's card shows their **shown** role, and nothing on their screen hints otherwise (`RULE-08`). |
| LOB-08 | The Storyteller sets **how many seats** there are, from 5 to 15, but never fewer than the players already seated. When every seat is taken, whoever joins next watches (`NET-09`). In the lobby, people switch between playing and watching themselves, or the Storyteller does it for them. A spectator needs a free seat to play. The number stays when the host changes (`NET-08`). Only the Storyteller changes the **seat order**, because neighbours matter (`rules.md`). |
| LOB-09 | Everyone in the room has a **character**, which is how they look on the map. They get a random free one when they join, and can choose another in the lobby. **No two people have the same one**, so you can always tell them apart. The lists show each person's character. It stays the same when the host changes or when someone returns to a game (`NET-08`, `NET-11`). The character of someone who was away for too long isn't given to newcomers, so they get it back unless someone chose it. |
| LOB-10 | In the lobby, the **host can remove** anyone but themselves, after an "Are you sure?". That person is told why and returns to the main menu, and their seat, role and character are free again. They can join again with the code, because there are no accounts to keep someone out. If they were away when they were removed, newcomers aren't given their character (`LOB-09`). During a game, only the Storyteller's "mark as gone" removes a player (`RULE-40`). |

### The game's screen (PLAY)

| ID | Requirement |
| --- | --- |
| PLAY-01 | Everyone who plays is shown in seat order: in a **numbered list** for players and spectators, which leaves most of the screen free, and in a **circle** for the Storyteller, who needs room for more and has to see who sits next to whom. Each has their character and name. Who is **dead** is grey and lies down, our own name has another colour, and at most **one short note** says what matters most now: hand up, on the block, left the game, reconnecting, or no vote (dead, with their last vote used). It all fits with 15 players and long names. Pointing at a player shows the whole name and everything there is to say. |
| PLAY-02 | The Storyteller's circle also shows everyone's role and, in words, every status (`ST-01`). Nobody else does (`NET-07`). |
| PLAY-03 | The top of the screen says which phase it is, and the time left if that phase has a timer (`RULE-13`). |
| PLAY-04 | The role card (`LOB-07`) says the role, its team and what it does. It opens by itself at the start and when the role changes, and otherwise **stays hidden** until the player opens it. |
| PLAY-05 | At night, whoever is awake is told what to do and chooses players in the list. They can change their choice until they press the button and are sure (`ST-14`). Then they wait, and are told if it was sent back (`ST-12`). Everyone who sleeps sees **the same calm screen** all night, whatever happens (`RULE-12`). |
| PLAY-06 | What a player learns is written as a sentence, and stays until they press OK or the next night starts. |
| PLAY-07 | The Storyteller has **one main button** that always names the next step, such as "Wake Ana (Empath)". Waking someone who doesn't choose anyone opens the question about what they learn at once. If someone can't choose, the Storyteller clicks for them (`ST-16`) or skips them. |
| PLAY-08 | A question to the Storyteller shows **what the player will read**, with the usual answer already picked, and says whether it's true if it may be false (`ST-11`). Players are clicked in the circle; roles and numbers are picked from lists. An answer that isn't allowed can't be sent, and the screen says why. |
| PLAY-09 | By day, everyone reads **what happened last** and what it takes to be executed: who died at night, how a vote ended, who will be executed if nothing changes. When a tie clears the block (`RULE-25`), it says who was saved. During a vote, two lines are always there: what happened last, such as the nomination, a claim or someone leaving, and below it the votes so far and how many are needed. The Storyteller also sees the votes while they are asked something. |
| PLAY-10 | Players **nominate, raise or lower a hand, and claim to be the Slayer** with buttons that only show when the rules allow it. The host still checks. While choosing someone in the list, they can cancel. A nomination or claim that is sent back (`ST-12`) tells only whoever made it. If whoever they chose leaves first, they read that instead. |
| PLAY-11 | During a vote, the **Butler** is reminded who their Master is. It never stops them from voting. |
| PLAY-12 | The Storyteller **clicks a player** in the circle to nominate, vote or claim for them (`ST-16`), to mark them as gone if their connection dropped (`NET-06`), or to write a **note** about them (`ST-01`). The main button names who is about to be executed. |
| PLAY-13 | When the game ends, everyone reads who won. Someone whose game was still trying to reconnect at that moment reads it in the lobby. If the host has left by then and the new host missed it too, those who were in the room tell them, and a win that was undone doesn't count. Whoever read something else before is corrected. The Storyteller then shows the roles, one player at a time or all at once (`ST-15`). The host takes everyone back to the lobby, and is asked first if some roles are still hidden. |
| PLAY-14 | The Storyteller always sees an **undo** button that names what it takes back, such as "Undo: Ana's nomination" (`ST-13`). |
| PLAY-15 | Next to the time, the Storyteller has buttons for **30 seconds less or more, pause and reset** (`ST-05`), only in a phase that has a timer. |
| PLAY-16 | What the Storyteller **announces** (`ST-07`) stands at the top of everyone's screen until the next phase, or the next announcement. |
| PLAY-17 | What the Storyteller needs only now and then is under **Tools**: announcements, the phase lengths (`ST-02`), and ending the game (`ST-09`). |
| PLAY-18 | Everyone can open the **log** (`ST-10`) at any time: what everyone knows, and what they learned or chose themselves in another colour. The Storyteller also reads everything secret. Once every role is revealed, everyone reads all of it. It closes by itself when its reader has to do something. |
| PLAY-19 | A **sound** calls people to the screen: they are awake, a vote begins, a tie clears the block, time is up, or an announcement. Each is clear enough to notice while people talk, except the one for waking up: it stays soft, so nobody hears it through someone's microphone. At night, only whoever is awake hears one. Returning to a game is quiet. |
| PLAY-20 | During a game, **music** sets the mood: mysterious at night, mellow during the talks, and a little tense during the discussion and the nominations, which share their music, so it goes on from one to the other. Dawn, **votes**, executions and dusk have none. Each of these moods has several tracks in a random order: a different one follows each time, after a short pause. A vote starts with a clear sound (`PLAY-19`) and then silence. After it, the music goes on where it stopped. At the end, after the sound of who won (`PLAY-21`), good and evil each have **their own music**, until the lobby. Music fades in and out. |
| PLAY-21 | Everyone hears the **big moments**: a bell at dawn, a lower one at dusk, a heavy sound for an execution (also the Virgin's), and the end of the game, with one sound for good and another for evil. An execution that ends the game only plays the sound of who won. Undo and returning to a game never repeat them. |
| PLAY-22 | Music and sounds **never give away a secret**. The night's music sounds the same whoever is awake, chosen or attacked. The bell at dawn is the same whether someone died or not. |
| PLAY-23 | Every track of the same mood sounds **equally loud**, whatever its file is like. The talks are the quietest, then the discussion and nominations, then the night, and the winners' music is the loudest. The music volume in the settings changes them all (`MENU-02`). |
| PLAY-24 | Players and spectators can **hide the player list**, and show it again, with **Q** or the **Players** button. It is shown at the start of each game. It comes back by itself while they have to choose someone in it, and can't be hidden until they have chosen. It also comes back when the game ends, because the roles are shown in it. This never tells anyone else that someone is awake (`RULE-12`). The Storyteller's circle can't be hidden. The buttons at the bottom are **icons**: pointing at one shows its name, its key and what it does. **R** opens or hides the role card and **L** the log. These keys do nothing while someone types or a window is open, but L also closes the log. |

### Main menu (MENU)

| ID | Requirement |
| --- | --- |
| MENU-01 | The game opens on the main menu. A person enters a name, then creates a room or joins one with its code, in capitals or not, and with or without spaces and dashes. They can cancel while connecting. If they were in a room that may still be open, they can return to it (`NET-11`). When something fails, the menu says why and keeps what they typed. |
| MENU-02 | The settings can be opened from the main menu, the lobby, and the **menu during a game**, which is also the way to leave it: music and sound volume, full screen and fewer animations. They work at once and are remembered on that computer, together with the last name used to create or join a room. A missing or damaged settings file means the usual settings. The settings close when the game starts, so they never cover the role card. Escape closes whatever is open, or opens the menu during a game. |
| MENU-03 | The main menu has **credits**, which name everyone whose work the game uses and say that it is a fan game. |
| MENU-04 | The main menu shows the game's version, so people can see that they have the same one. |

**Acceptance**
- Given roles were dealt, when the Storyteller role is handed to a player, then the old Storyteller has that player's seat, and nobody has a role.
- Given 4 players, when the Storyteller presses Start, then the game does not start and the reason is shown.
- Given 7 players, when 1 Outsider is given out, then the game can't start (7 players need 0 Outsiders).
- Given 7 players, when the Baron is given out, then the counts change to 3 Townsfolk and 2 Outsiders, and they change back when the Baron is taken back.
- Given a player has the Drunk, when the game starts, then the Storyteller must pick a Townsfolk role that is not in play for them to be shown.
- Given a player has the Fortune Teller, when the game starts, then the Storyteller must pick a good player as the red herring (`RULE-09`).
- Given a player has the Drunk, then their role card shows the shown role, never "Drunk".
- Given 5 to 15 players, when the Storyteller asks for a random game, then it can always start.
- Given 7 seats and 7 players, when someone joins, then they watch, and can't play until a seat is free or added.
- Given 9 players, when the Storyteller asks for 7 seats, then it is refused and nobody loses their seat.

---

## 3. Storyteller and phases (ST)

| ID | Requirement |
| --- | --- |
| ST-01 | The Storyteller has a private **Grimoire**: every player's role, alignment, statuses (dead, poisoned, protected, Master, red herring, ability used), and a notes field per player. For the Drunk it shows both the real and the shown role. **Notes** are at most 60 letters, only ever sent to the Storyteller, and not in the log. Undo leaves them alone. They are gone when the game ends or the host changes. |
| ST-11 | Whenever a player would learn something, the Grimoire first shows it to the Storyteller, starting from the true answer. They confirm it even when there is nothing to choose, so that a wait doesn't mean the player is poisoned or the Drunk. A false answer is only possible where the rules allow it (`RULE-61`). It also asks how the Recluse or the Spy registers, and says which ability and question it's for (`RULE-63`). |
| ST-02 | Some phases have a **timer** (`RULE-13`), shown to everyone. The Storyteller can set how long each of those lasts, from 5 seconds to an hour, in the lobby or mid-game. In the lobby, everyone can look at the lengths. The current phase keeps its time until its timer is reset. The lengths stay for every game in the room. |
| ST-03 | When the timer runs out, everyone sees "Time's up". The phase **does not change** until the Storyteller advances it (`RULE-13`). |
| ST-04 | The Storyteller can advance the phase **at any time**, with or without the timer having run out. |
| ST-05 | The Storyteller can pause or reset the timer, and **add or take away time**, in a phase that has one. Taking time away leaves at least 5 seconds. Once time is up, more can still be added. |
| ST-06 | At night, the Storyteller steps through the **night order** (`rules.md` §8). For each role it shows who to wake and what they may choose, and records the result. The player picks their own targets, from a list with the living first, then the dead. Someone who died tonight stays among the living until dawn (`RULE-12`). |
| ST-07 | The Storyteller can send private info to one player (e.g. "2" for the Empath) and make public announcements, chosen from a list of ready-made ones. Undo doesn't take those back, because everyone has heard them. |
| ST-08 | The Storyteller opens and closes nominations, and the vote count is computed automatically (`RULE-24`, `RULE-25`). |
| ST-09 | The Storyteller can end the game manually and choose the winner (`RULE-41`). |
| ST-10 | Every Storyteller action is written to a **game log**, undone ones included. Everyone can read all of it after the game, once every role is revealed (`ST-15`). |
| ST-12 | Every **night pick, nomination and claimed day ability** waits until the Storyteller confirms it, or sends it back. Everyone sees a waiting nomination or claim. Only the picker sees a waiting pick. If it raises a question, such as how the Recluse registers, answering that confirms it. One action waits at a time. If an action would end the game, the Storyteller is told who would win first. |
| ST-16 | The Storyteller can **act for a player** who can't use the controls: pick for whoever is awake, nominate, claim a day ability, and raise or lower a hand. The same rules apply as if the player did it, and that player sees what was done for them. |
| ST-13 | The Storyteller can **undo**, one step at a time, back to the start of the current night or day. Starting the night, or dawn, can itself be undone until something is done after it. If someone has left since the game started, undoing the start takes back every choice from before the first night, and asks again. Undo says what it takes back, and warns if people have already seen it. Leaving, hands, announcements, notes and the timer aren't steps. Nothing can be undone once a role is revealed at the end (`ST-15`). Leaving can't be undone either, so undo is refused if the game would be over afterwards because someone has left, whether or not it already was. By day, everyone is told that the Storyteller went back a step. At night, only the players it concerns notice. |
| ST-14 | The screens ask "Are you sure?" before sending a player's night pick, nomination or claim, and before the Storyteller acts for a player, ends the game, or undoes something people have seen. Confirming a player's action is one tap, with the true answer already selected. |
| ST-15 | When the game ends, only the **winner** is announced. The Storyteller then reveals the roles, one player at a time in any order, or all at once. Each player is shown with the role they **started with**, even if it changed during the game. The Storyteller says so themselves if it did. |

**Acceptance**
- Given the day timer reaches 0, then all players see "Time's up" and the phase is still Day.
- Given the day timer has 2 minutes left, when the Storyteller advances, then the game moves to Night.
- Given the night order, when the Storyteller reaches a role that is not in play or is dead, then it is skipped.
- Given a healthy Empath, when they wake, then they learn nothing until the Storyteller confirms the true number.
- Given the Poisoner's pick was confirmed by mistake, when the Storyteller undoes it, then nobody is poisoned and the Poisoner can pick again.

---

## 4. Movement (MOVE)

| ID | Requirement |
| --- | --- |
| MOVE-01 | Top-down movement with **WASD**. Arrow keys also work. |
| MOVE-02 | Diagonal movement is the same speed as straight movement. |
| MOVE-03 | Players collide with walls and obstacles. They do not block each other. |
| MOVE-04 | Players can enter and leave **buildings** through doors. |
| MOVE-05 | During the **night**, players can move inside their own house, but can't leave it. They can see outside, but it's dark. |
| MOVE-06 | The host is the authority on positions. Other players' movement looks smooth on each client. |
| MOVE-07 | Spectators move a free camera. They have no body in the world and cannot be seen or collided with. |
| MOVE-08 | Dead players can still move. They are shown as ghosts. |
| MOVE-09 | The **Storyteller has a character on the map**, moved with the same controls. They can enter any building, and move freely at night. By day everyone sees them. At night they are invisible, except to the player whose house they're in, so nobody can see who they visit. |
| MOVE-10 | The Storyteller can **teleport** to any player in the game. |
| MOVE-11 | At **dusk**, the Storyteller sees who is still outside, and can bring everyone home with one click. That includes players who lost their connection. The night can't start before everyone is home (`RULE-16`). |

**Acceptance**
- Given a player holds W and D, then they move diagonally at normal speed.
- Given it is night, when a player walks to their door, then they can't go out.
- Given it is dusk and 3 players are outside, when the Storyteller brings everyone home, then they can start the night.

---

## 5. Proximity voice chat (VOICE)

| ID | Requirement |
| --- | --- |
| VOICE-00 | There are three voice channels: **proximity voice**, for seated players (living or dead); the **Storyteller's voice**, heard by everyone (`VOICE-06`); and the **spectator channel**, for spectators only (`VOICE-12`). Spectators never use proximity voice. |
| VOICE-01 | Players hear each other by **distance**: full volume within **near range**, fading to silent at **far range**, and silent beyond it. Default: near = 4 tiles, far = 10 tiles, both adjustable. |
| VOICE-02 | Voices are **positional**: a voice to your left sounds from the left. |
| VOICE-03 | **Buildings block sound.** A player inside a building hears only people inside the same building. A player outside hears only people outside. Sound does not pass through walls in either direction. |
| VOICE-04 | No role changes what a player can hear. The only voice that passes through walls is the Storyteller's (`VOICE-06`). |
| VOICE-05 | During the **night**, players can talk, but are alone in their houses, so only a Storyteller who is in the house hears them (`VOICE-03`). |
| VOICE-06 | By **day**, the **Storyteller's voice is heard by everyone**: every player (living or dead) and every spectator, at full volume, anywhere on the map. It does not fade with distance and buildings do not block it. At **night**, only the player whose house they're in hears them, unless the Storyteller switches to everyone. |
| VOICE-07 | The Storyteller can switch to **private talk** with one player at any time. Only that player hears it. Other players and spectators do not, so secret information stays secret. |
| VOICE-13 | The Storyteller **hears players by proximity** from their character's position, using the same range and building rules as players (`VOICE-01`, `VOICE-03`). In private talk they also hear that player, wherever they are. They never hear spectators (`VOICE-09`). |
| VOICE-08 | Dead players talk normally (same proximity rules). |
| VOICE-09 | **Spectators** listen to players using the same proximity rules as players, measured from their camera position. They can never be heard by players or the Storyteller. |
| VOICE-12 | Spectators talk to each other on the **spectator channel**: every spectator hears every other spectator at **full volume**, with no distance fade and no building blocking. |
| VOICE-10 | Push-to-talk and open mic are both available. Each player can mute or adjust any other player's volume locally. |
| VOICE-11 | A small icon shows who is currently talking among the players you can hear. |

**Acceptance**
- Given two players 3 tiles apart outside, then each hears the other at full volume.
- Given two players 7 tiles apart outside, then each hears the other at partial volume.
- Given two players 12 tiles apart, then neither hears the other.
- Given one player inside a building and one just outside its wall, then neither hears the other.
- Given a spectator speaks, then no player and not the Storyteller hears them.
- Given two spectators with cameras at opposite ends of the map, when one speaks, then the other hears them at full volume.
- Given a spectator's camera is 3 tiles from a talking player, then the spectator hears that player at full volume.
- Given the Storyteller is inside a building, when they speak normally, then every player and spectator hears them at full volume.
- Given the Storyteller is in private talk with a player, then no other player and no spectator hears it.
- Given a player talks 12 tiles from the Storyteller's character, then the Storyteller does not hear them.

---

## 6. Out of scope for v1

- Continuing a game after its host leaves (`NET-08`). The room stays, the game doesn't.
- Room passwords.
- Text chat (could come later for accessibility).
- Custom role scripts or role editors.
- Matchmaking with strangers. v1 is room codes only.

---

## 7. Traceability

Every issue should name the requirement IDs it covers, and every test name should include one.
That way, searching for `VOICE-03` finds the rule, the issue, the PR and the tests.
