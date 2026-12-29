# BotCh: Roadmap

What's being worked on, what comes next and what waits. This is the only checklist: tick or move a line
here when it changes. What each feature must do is in [requirements.md](requirements.md).

Last updated: 2026-12-29

## Now: version 0.2.0, a whole game on screen

- [x] Player list, role card, night, day and the end of the game
- [x] The Storyteller's tools: undo, timer, notes, announcements, ending the game
- [x] The log, sounds and the menu during a game
- [x] A message and a sound when a tie clears the block
- [x] Pull request into `develop`
- [x] Raise the version to 0.2.0
- [ ] Build new zips
- [ ] Merge `develop` into `main`

### Test with real people

- [ ] A whole game with at least 5 players and a Storyteller
- [ ] The host loses internet for 20 seconds: everyone keeps their role
- [ ] A player closes the game and returns: same seat and role
- [ ] The web version together with the Windows version, on two networks
- [ ] Someone on mobile data
- [ ] Full screen on Linux

## Next, in this order

1. **The town and walking around** (`MOVE-01` to `MOVE-11`). The design is in [town-plan.md](town-plan.md),
   which also lists what is still to decide and which art to draw. Comes with changeable key bindings in
   the settings.
2. **The mood of each phase:** try the shader in the real game, then decide which moods to keep.
3. **Lights** in the town. Test the speed in the browser early.
4. **Proximity voice** (`VOICE-00` to `VOICE-13`). Until then, people talk in a call of their own.
5. **Journal:** a notebook for each player, filled in with what they were told, true or not. Everyone can
   edit their own, so it never proves anything.

Voice and the journal come after the town. Whether voice goes before the mood and the lights isn't decided.

## Look for old bugs

Each one in a new session, with the fixes on their own branch. A folder review finds mistakes inside a part.
Following one action through the game finds mistakes between the parts.

Before friends get 0.2.0:

- [ ] `src/net`: who may see what
- [ ] A night pick, from the player to the Storyteller and back
- [ ] Fix: reveal the role each player started with, not the one they changed into (`D-13`, `IT-END-09` in
      [test-cases.md](test-cases.md))

Before the town:

- [ ] `src/autoloads`: nearly everything depends on it
- [ ] `server/room-service`
- [ ] `src/abilities`, compared with [rules.md](rules.md)
- [ ] `src/data`: days, votes, nights and undo
- [ ] A nomination and vote, up to the execution
- [ ] A player who drops out and returns

For a folder: `/code-review medium --include-pre-existing src/net`

## Whenever there's time

- [ ] Draw the icons: 22 roles (16 x 16) and 11 marks (12 x 12). Try five first: Empath, Butler, Imp, raised
      hand, poisoned. Words are used until then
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
