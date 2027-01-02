# BotCh: Roadmap

What's being worked on, what comes next and what waits. This is the only checklist: tick or move a line
here when it changes. What each feature must do is in [requirements.md](requirements.md).

Last updated: 2027-01-02

## Now: version 0.2.0, a whole game on screen

- [x] Player list, role card, night, day and the end of the game
- [x] The Storyteller's tools: undo, timer, notes, announcements, ending the game
- [x] The log, sounds and the menu during a game
- [x] A message and a sound when a tie clears the block
- [x] Pull request into `develop`
- [x] Raise the version to 0.2.0
- [x] Build new zips
- [x] Merge `develop` into `main`

### Test with real people

- [ ] A whole game with at least 5 players and a Storyteller
- [ ] The host loses internet for 20 seconds: everyone keeps their role
- [ ] A player closes the game and returns: same seat and role
- [ ] The web version together with the Windows version, on two networks
- [ ] Someone on mobile data. Time how long joining takes: over 3 seconds is too close to the limit of 5
- [ ] The host moves from Wi-Fi to a hotspot during a game: the game goes on
- [ ] Full screen on Linux

## Before the first game night, in this order

A good first game makes people want to play again, so this comes before the town and the tests above.

- [ ] **Hide the player list**, with keys and hints for the buttons: stage 1 of
      [the plan](#the-plan-for-the-guide-and-the-player-list)
- [ ] **The Guide:** what every role does, and what the phases and words mean, so new players don't have to ask out
      loud. Stages 2 and 3 of the same plan
- [ ] **Put the role and mark icons on the game's screens.** Words are used until then
- [ ] **Look at every screen**, as a player and as the Storyteller, with long names and a full room. Fix what is
      cramped, unclear or slow
- [ ] **Listen to a whole game**, and change whatever is too loud or too quiet
- [ ] **A short check with one friend**, on two networks and with a new build: join, drop out, return, and the host
      leaves once
- [ ] The Storyteller practises with the tools once
- [ ] **The game night:** the first whole game from the list above. Host it from the Windows version, because a browser
      host can lose the room in a hidden tab (D-60)

## Next, in this order

1. **The town and walking around** (`MOVE-01` to `MOVE-11`). The design is in [town-plan.md](town-plan.md),
   which also lists what is still to decide and which art to draw. Comes with changeable key bindings in
   the settings.
2. **The mood of each phase:** try the shader in the real game, then decide which moods to keep.
3. **Lights** in the town. Test the speed in the browser early.
4. **Proximity voice** (`VOICE-00` to `VOICE-13`). Until then, people talk in a call of their own.
   The plan is [below](#the-plan-for-proximity-voice), and its trial can come before the town.
5. **Journal:** a notebook for each player, filled in with what they were told, true or not. Everyone can
   edit their own, so it never proves anything.

Voice and the journal come after the town. Whether voice goes before the mood and the lights isn't decided.

## The plan for the Guide and the player list

Planned on 2027-01-02, and nothing is built yet. On its own branch from `develop`. Stop after each stage for a
review. It needs no game rules and no network code.

**The Guide** is one window over the screen, opened with a button or **G**. Tabs stick out of its top edge, like the
menu in Stardew Valley: Roles, Phases, Terms and Basics. The open tab is joined to the page. Each page has a list on
the left, and what you chose is explained on the right. The tabs have words, not icons.

**The player list** hides and shows with **Tab** or a **Players** button.

**The buttons at the bottom** of the game screen only show an icon. Pointing at one shows its name, its key and what it
does. Until the owner has drawn an icon, its button shows the short name instead.

| Button | Key | What it says when you point at it | Icon to draw |
| --- | --- | --- | --- |
| Role | R | Look at your role, or hide it | A card with a question mark |
| Log | L | Read what has happened so far | A scroll |
| Guide | G | Look up roles, phases and words | An open book |
| Players | Tab | Show or hide the player list | Two heads |
| Menu | Escape | Change the settings or leave the game | A gear or three lines |
| Tools (Storyteller) | none | Announce something, set phase lengths or end the game | A hammer or wrench |
| Undo (Storyteller) | none | Take back the last step | An arrow bending back |

Undo keeps its words next to the icon, because they name what it takes back. It has no key, so nobody undoes something
by accident. Buttons that do something in the game, such as "Nominate", keep their words too.

### Stage 1: hide the player list

- [ ] Add it to the requirements as `PLAY-24`. In [town-plan.md](town-plan.md), change "while Tab is held" to pressing
      Tab once to show and once to hide. The town later adds where everyone is to this same list
- [ ] Add Tab, R and L to the Input Map, Godot's list of named keys, so the key settings can change them later. They do
      nothing while someone types
- [ ] Shorten "My role" to "Role". Pointing at any button in the table above shows its name, key and what it does. The
      key is read from the Input Map, so it stays right when someone changes it
- [ ] Add the **Players** button to the bottom of the game screen, for players and spectators. The Storyteller's
      circle can't be hidden
- [ ] The list comes back by itself when you have to choose someone, at night or to nominate or claim, and hides again
      afterwards. It also comes back when the game ends, because the roles are shown in it
- [ ] Tab does nothing to the list while a window is open. Godot normally uses Tab to jump between buttons, so check
      that the arrow keys still do that
- [ ] Tests: each button and its key, typing those letters in a note, a changed key in the hint, choosing with a
      hidden list, the end of the game, and the Storyteller

### Stage 2: the Guide with its Roles

- [ ] Add it to the requirements as `MENU-05`
- [ ] Add G to the Input Map, and the Guide's hint
- [ ] Build the window once, in `main.tscn` like the settings, with Godot's `TabContainer` in our colours. Only show
      tabs that are finished
- [ ] The Roles tab: all 22 by team, with the texts the role cards already use. The list scrolls
- [ ] A **Guide** button in the main menu, the lobby and the game, for everyone. In the game it comes after Log
- [ ] G, Escape and Back close it. Typing a "g" in a text box never opens it
- [ ] It closes by itself when you have to do something, like the log, and when the screen changes
- [ ] It never gives away a secret: it looks the same for everyone, and doesn't mark your role or the roles in play
- [ ] Tests: every role is there, each way to open and close it, typing a "g", and the same Guide for a player, the
      Drunk and the Storyteller

### Stage 3: Phases, Terms and Basics

- [ ] **Phases:** what happens in each one, and what you can do in it
- [ ] **Terms:** the words from the glossary in [rules.md](rules.md) that players meet, and "on the block"
- [ ] **Basics:** how each side wins, nominating and voting, what the dead can do, and how many of each team there are.
      Those numbers come from `constants/distribution.gd`, so they can't differ from the real ones
- [ ] The owner checks every text against [rules.md](rules.md)
- [ ] Tests: every phase has a text, and the longest text fits at 640 x 360

### When the icons are drawn

- [ ] The owner draws the seven icons: 12 x 12, in the style of the marks in `assets/Icons/`. No blue or red, which mean
      good and evil there, and easy to see on an orange button
- [ ] The owner makes the red herring's fish red, because that player looks like the Demon to the Fortune Teller
- [ ] Put them on the buttons instead of the names. Undo keeps its words

To try by hand after each stage: the keys in the web version too, because browsers also use Tab.

## The plan for proximity voice

Suggested on 2026-12-31, and nothing is built yet. Stop after each stage for a review.

**How it works:** your game records you and shrinks the sound with Opus, a way to compress speech. The host sends
it only to the people who may hear you, and their games play it with the right volume and direction. Voices always
go through the host. Sending them straight to each other would tell every game who is near, even the Storyteller
who is invisible at night (`MOVE-09`).

**The plugin to try:** [TwoVoIP](https://github.com/goatchurchprime/two-voip-godot-4) (MIT, Godot 4.6). Start with
6.6.2, because its author calls the 7.0 versions unstable. It has web builds, but we found no proof that they were
tested.

### Stage 1: a trial, on a branch that is never merged

The question: can a Windows player and a browser player talk clearly in one room? No distance, walls or design.

- [ ] Open the plugin's [browser demo](https://goatchurch.itch.io/twovoip-mqtt) in Chrome, Edge and Firefox
- [ ] Add the plugin on `trial/voice`, and check that the game still starts on Windows
- [ ] Turn on Extensions Support in the web export. Check that the web version still starts and joins a room, and
      note how much bigger the download is
- [ ] Record, shrink and play your own voice on one computer, on Windows and in the browser
- [ ] Send it through the host in the lobby, with push-to-talk. Lost sound is skipped, never sent again
- [ ] Talk for 10 minutes on two networks, once with the Windows player as host and once with the browser player
- [ ] Write down the delay, the host's upload, any stutter or echo, and whether the game itself got slower

It works if both understand each other easily, the delay is under about 0.3 seconds, and the game stays smooth.
If only the browser fails, try the browser's own microphone and Opus through JavaScript. If that fails too, the
owner chooses: a paid voice service, or voice only on Windows and Linux at first.

### After the trial

- [ ] **Stage 2, basic voice in the lobby:** choosing a microphone, push-to-talk and open mic, mute and volume for
      each person, and who is talking (`VOICE-10`, `VOICE-11`)
- [ ] **Stage 3, who hears whom:** distance, direction, buildings and shared places (`VOICE-01` to `VOICE-04`,
      `VOICE-08`). Needs the town and walking around
- [ ] **Stage 4, the special voices:** the Storyteller to everyone, private talk, the night and spectators
      (`VOICE-05` to `VOICE-07`, `VOICE-09`, `VOICE-12`, `VOICE-13`)
- [ ] **Stage 5, a full room:** real people, slow internet and a host in a browser. Fix the hidden tab (D-60) first,
      or voices stop when that host hides the tab

The owner writes the check "may A hear B?", because it keeps secrets like `view_sender.gd` does. The host must not
send a voice to someone who may not hear it: muting it on their computer isn't enough. Claude builds the sound,
the sending and the screens, and writes the tests.

## Look for old bugs

Each one in a new session, with the fixes on their own branch. A folder review finds mistakes inside a part.
Following one action through the game finds mistakes between the parts.

Before friends get 0.2.0:

- [x] `src/net`: who may see what
- [x] A night pick, from the player to the Storyteller and back
- [x] Fix: reveal the role each player started with, not the one they changed into (`D-13`, `IT-END-09` in
      [test-cases.md](test-cases.md))

Before the town:

- [x] `src/autoloads`: nearly everything depends on it
- [x] `server/room-service`
- [x] `src/abilities`, compared with [rules.md](rules.md)
- [x] `src/data`: days, votes, nights and undo
- [x] A nomination and vote, up to the execution
- [x] A player who drops out and returns

### Fix what the reviews found

The bugs are D-31 to D-75 in [test-cases.md](test-cases.md). Each group gets its own branch, in this order.

Before playing with friends:

- [x] Keeping your seat: returning, wrong codes, leaving while reconnecting, taking over a room (D-31 to D-36)
- [x] The lobby and the room: short drops, a Storyteller who leaves (D-37 to D-40, D-67, D-69 to D-71)
- [x] Refuse giving the Storyteller to someone who is away, written by the owner (D-68)
- [x] Wrong or secret information: the Demon, the Drunk, setup questions (D-41 to D-44, D-72, D-73)
- [x] The abilities, written by the owner: Fortune Teller, Monk, Ravenkeeper, Undertaker, Washerwoman, Imp
      (D-45 to D-49)

After that:

- [x] Votes and undo (D-50 to D-54, D-74)
- [x] Connecting (D-55 to D-57), and who won when the new host was away too (D-66)
- [x] What the screens say during a vote (D-58, D-59)
- [ ] The room service (D-61 to D-65, D-75). It has to be put online again afterwards
- [ ] Try to keep a browser host's game running in a hidden tab (D-60): host in Chrome, Edge and Firefox, hide the
      tab for 10 minutes, and see if a friend can still join. Then change `NET-16` and the lobby's warning
- [ ] The Storyteller chooses which statuses a poisoned Spy sees, not only the roles. A feature, so plan it first

For a folder: `/code-review medium --include-pre-existing src/net`

## Whenever there's time

- [x] Draw the icons: 22 roles (16 x 16) and 11 marks (12 x 12), in `assets/Icons/`
- [x] Music for each phase and for who won, all equally loud (`PLAY-20`, `PLAY-23`), and the bells, execution,
      vote and winner sounds (`PLAY-19`, `PLAY-21`)
- [ ] Close the five old Dependabot pull requests: three updates were made by hand, and the other two are for
      tools CI no longer uses
- [x] Use the same fixed `gdtoolkit` version in CI and on our own computers
- [ ] Protect `develop` and `main`, so only green pull requests can be merged

## Where to find more sounds

Look in `assets/Sounds/` first: the Ninja Adventure pack also made our music, so its sounds fit best. Check the
licence on the page before downloading, and that the sounds weren't made with AI. CC0 needs no credit.

- [ ] Listen to these and note which ones fit:
  - [512 Sound Effects (8-bit style)](https://opengameart.org/content/512-sound-effects-8-bit-style): the
    biggest choice, CC0
  - [7 Assorted Sound Effects](https://opengameart.org/content/7-assorted-sound-effects-menu-level-up): menu
    and level up, CC0
  - [GUI Sound Effects](https://opengameart.org/content/gui-sound-effects): clicks, positive and negative, CC0
  - [JRPG Style UI Sounds](https://opengameart.org/content/jrpg-style-ui-sounds): CC-BY 3.0, so the credits
    must name the author
  - [Kenney's Interface Sounds](https://kenney.nl/assets/interface-sounds): cleaner and more modern, CC0
  - [Ninja Adventure](https://pixel-boy.itch.io/ninja-adventure-asset-pack): newer versions may have more
    sounds, CC0

## Later, or maybe

- The town, with a slowly moving camera, behind the main menu. Needs the town first
- The relay, for people whose router blocks direct connections. It needs billing set up at Cloudflare
- A version for phones
- Reporting bugs from inside the game

What v1 leaves out on purpose is in [requirements.md](requirements.md), section 6.

## Decided, so we don't discuss it again

- Builds are only shared with friends for now.
- The picture only grows in whole steps, so black borders in a large window are intended.
- No AI-made art in the game.
- The Butler's vote isn't enforced. They only get a reminder.

## Done

| Version | What it brought |
| --- | --- |
| 0.1.1 | Online rooms on Windows, Linux and the web, the lobby, seats, roles and settings |
| Before that | All 22 Trouble Brewing roles and the rules of a whole game |
