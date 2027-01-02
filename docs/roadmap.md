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
- [ ] Put the icons on the game's screens. Words are used until then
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
