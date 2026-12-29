# BotCh: Town Plan

The design of the town: what is decided, and the layout. It isn't built yet. When it gets built is in
[roadmap.md](roadmap.md), and the rules for movement and voice are in [requirements.md](requirements.md).

## What the town needs

| Wish | How it can work |
| --- | --- |
| **Every house has a banner and shows who lives there** | A banner next to the door, with the player's character and name on it. The game writes those while it runs, so no new art is needed for them |
| **Buildings show their name and who is inside** | A label above the door: "Tavern (3)", and the names when you're close to it or point at it |
| **Tab shows all players and where they are** | A panel while Tab is held: character, name, dead or alive, and the area, such as "Library" |
| **Minimap with highlighted areas** | Yes, that's possible, and not hard. The town is divided into named areas. The minimap draws them, lights up yours, and shows the characters inside each. Pointing at an area names it |
| **Marked spots in the square** | One for each seat, in seat order. People can walk there themselves. When nominations open, whoever is still outside the square is teleported to their spot. Nominating itself happens on screen |

**What must stay secret:** at night, the list and the minimap show every player at home, and never the Storyteller, or people
could see who is visited (`MOVE-09`).

## The layout

88 x 70 tiles, **with ovals and winding paths instead of straight lines** (decided). The homes are the outer ring, in seat
order. The shared places are around the oval square. A lane winds past all the homes, and seven paths lead from it to the square.
Checked by a script: nothing overlaps or blocks a path, and every place can be reached. One letter below is one tile, and a
character is one tile too (16 x 16 pixels). The checks used two, so there is room to spare.

```
 0 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
 1 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
 2 ^^^^^^^^^^^^^^^^^^^.............."..YY.............................YY^^^^^^^^^^^^^^^^^^^
 3 ^^^^^^^^^^^^^^^^.........YY*........YY++++cccc*....++++dddd...YY...YY...^^^^^^^^^^^^^^^^
 4 ^^^^^^^^^^^^^^..WWW.WWW..YY..bbbb.....+**+cccc!....+**+dddd!..YY".....YY..^^^^^^^^^^^^^^
 5 ^^^^^^^^^^^^....WWW.WWW.....*bbbb!"...++++cccc!*...++++dddd!..........YY....^^^^^^^^^^^^
 6 ^^^^^^^^^^^*....WWW.WWW.....*bbbb!.....===================."..............*..^^^^^^^^^^^
 7 ^^^^^^^^^...WWW............."===.===========================."""........"...*..^^^^^^^^^
 8 ^^^^^^^^....WWW.......YY.....==================================....eeee.++++....^^^^^^^^
 9 ^^^^^^^.."..WWW.......YY...=========="""........"....".==========.*eeee!+**+..YY*^^^^^^^
10 ^^^^^^^......++++aaaa....=======..."*........YY......"====..======*eeee!++++..YY.^^^^^^^
11 ^^^^^^.YY.YY.+**+aaaa!.=========.......YY....YY.YY....===...*."=======......".....^^^^^^
12 ^^^^^..YY*YY.++++aaaa!=====...===......YY.......YY...===."..YY..======..YY.........^^^^^
13 ^^^^^............========""....===.."....*YY........===.....YY."..====..YY.......YY^^^^^
14 ^^^^.............=======......."===....YY.YY..YY.."===.......YY....====".........YY.^^^^
15 ^^^^..............====*.......*..===.".YY.....YY..===*.......YY.....===...."."......^^^^
16 ^^^..YY..........====.....YY..YY..===............===="...............==="....*....YY.^^^
17 ^^^".YY...YY."..====......YY..YY...===....CCCC...===....YY...YY..YY.".===.....YY..YY.^^^
18 ^^^.......YY...====...............*.===...CCCC."===.."..YY.."YY..YY...==="....YY"....^^^
19 ^^^...........====..................===...CCCC..===....................===........YY.^^^
20 ^^++++oooo..*====.....YY......LLLL.*.==...CCCC..==..KKK"...*.......YY..===..ffff.*YY..^^
21 ^^+**+oooo!.*===."....YY.TTTT.LLLL...==.."CCCC".==..KKK."........".YY.".===*ffff!.."..^^
22 ^^++++oooo!.===*.......".TTTT.LLLL...===*======.==="KKK".VVVV...........===*ffff!.....^^
23 ^^..."===========*.......TTTT"LLLL====================...VVVV.........=========...WWW.^^
24 ^^.YY.============.."===.TTTT.=========================="VVVV"."....===========...WWW.^^
25 ^^.YY.."..====.==========TTTT"========i::!::*:!::i===========.."========.===......WWW.^^
26 ^^.........==...==================*:::i::::::::::i:*::======="========...===."........^^
27 ^^.YY.YY..===.,,,,===,,,========*:::::::::::::::::::::::==========+++++++===...YY..YY.^^
28 ^^.YY.YY..===,,,,,,,,YY,,=====:i::::::p::::::::::::::::::i======+++,,,,,++==...YY..YY.^^
29 ^^..*."...==.,YY,,,,,YY,,.===::i::::::p::::::::::::p:::::i:===.++,,,,,,,,+==..........^^
30 ^^.YY.....==.,YY,,,",,,,,.===:::::::::BBB:::::::BBBp:::::::===.+,,,,g*,,,+===*........^^
31 ^^.YY...*===.,,""~~~,",,,===::::::::::::::::::::::::::::::::===+,g*,,,,g*+===.........^^
32 ^^.......===.,,,~~~~~"",,===::::::::::::::::::::::::::::::::===+,,,,,,,,,+===.........^^
33 ^^..nnnn.===.,,~~~~~~~,",===*:::::::::::::::::::::::::::::::===+YY,,,,,,,+===..gggg...^^
34 ^^.*nnnn!===.,,~~~~~~~~",===:::::::::::f::::::::::f:::::::::===+YY,,,,,,,+===.*gggg!..^^
35 ^^.*nnnn!===.,,~~~~~~~~,,===:::::::::::::::::::::::::::::::*===,,,,,,,,,,,===.*gggg!..^^
36 ^^..========.,,~~~~~~~~,,===:::::::::::::::::::::::::::::::*===,,,,,,,,,,,========....^^
37 ^^".========.,,"~~~~~~~",===*:i:::O::p:::::::::::::p:pp::::*===+,,,,,,,YY+========....^^
38 ^^......====*,,,,~~~~~,,,===::i:::O::pBBB:::::::BBBpp:::::i:===+,,,,,,,YY+====........^^
39 ^^.......===",,,,,~~~,",,.===::::::::::::::NNN::::::::::::i===++,,,,,,,,,+===.........^^
40 ^^....YY.===.,YY,",""YY,,.===::::::::::::::::::::::::::::::===+,,g*,,,,g*+===.........^^
41 ^^....YY"===.,YY,,,,,YY,,=====::*:::::::::::::::::::::::::====++,,,,g*,,,+===.........^^
42 ^^........==..,,,,,,,,,=========:::i:::::::::::::::i::::=======++,,,,,,,,+===*...YY*..^^
43 ^^........==..,,,,,,,=====..======:i:::::::::::::::i::======.===++++++++++===.YY.YY...^^
44 ^^........===."....======."...========::*!:::::!*:========.".====....===..===.YY."....^^
45 ^^...mmmm*===....======.++++,,,+========================,,++++===============.".......^^
46 ^^"**mmmm!.=="=======*..+,YY,,,+++====================+,,,,,,++=============.hhhh.++++^^
47 ^^..*mmmm!.========"....+,YY,,,,,++++++++======,+++++++,,,,,,,++++++++,,====*hhhh!+**+^^
48 ^^...============*......+,,,,**,,**,,WWW++++==,,,##,,,##,,,##,,,##,,,,,,,===*hhhh!++++^^
49 ^^...==========.........+,*BBB,ss,BBBWWW,,,,===*,##,,,##,,,##,,,##,,,,,++=======......^^
50 ^^^...."..======........+,,,,,,ss,,,,WWW,,,,===+,,,,,,,,,,,,,,,,,,,,,,,+========.....^^^
51 ^^^.......".*====.".llll++,*,**,,**,,,WWW*,,===+,,,,,,,,,,,,,,,+++++++++====.........^^^
52 ^^^.".........====.*llll!+,BBB,,,BBBYYWWW++===++,,##,,,##,,,##,+iiii.."===*"...YY....^^^
53 ^^^..YY........====*llll!+,,**,,,*,*YYWWW+====+,,,##,,,##,,,##,+iiii!.====."...YY....^^^
54 ^^^^.YY.YY......=======..+,,,,,,,,,,,,,,++===++,,,,,,,,,,,,,,,,+iiii!====.....".."..^^^^
55 ^^^^....YY.......======..+++++,,,++++++++===.+++++++++++++++++++===.====......""....^^^^
56 ^^^^^..............======..*...kkkk.....===.....................=======......WWW...^^^^^
57 ^^^^^......"....YY...=======..*kkkk!....==="....++++jjjj........======.......WWW...^^^^^
58 ^^^^^^.WWW.."...YY.....========kkkk!....===.....+**+jjjj!......======.....YY.WWW..^^^^^^
59 ^^^^^^^WWW..YY...........===========....==="....++++jjjj!..========.......YY....*^^^^^^^
60 ^^^^^^^WWW..YY........".....====================================="........*......^^^^^^^
61 ^^^^^^^^..........YY............==============================..*.....YY........^^^^^^^^
62 ^^^^^^^^^.........YY"....YY......."....===================.....YY.....YY.......^^^^^^^^^
63 ^^^^^^^^^^^...YY..*......YY....WWW...."............"*....."....YY.........YY.^^^^^^^^^^^
64 ^^^^^^^^^^^^".YY.......".......WWW"..YY........""...............*.YY.YY...YY^^^^^^^^^^^^
65 ^^^^^^^^^^^^^^......"..........WWW"..YY.."..........YY......".....YY.YY...^^^^^^^^^^^^^^
66 ^^^^^^^^^^^^^^^^*..YY....YY...............YY........YY....YY..YY..."....^^^^^^^^^^^^^^^^
67 ^^^^^^^^^^^^^^^^^^^YY....YY*..............YY............".YY..YY.....^^^^^^^^^^^^^^^^^^^
68 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
69 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
```

`a` to `o` homes 1 to 15 · `!` banner · `C` Chowking · `T` town hall · `L` library · `K` bakery · `V` tavern · `#` market stall · `+` fence ·
`g` grave · `~` pond · `s` statue · `:` square · `=` path · `,` open place · `.` grass · `^` forest ·
`Y` tree of 2 x 2 · `W` tree of 3 x 3 · `B` bench · `*` flowers · `"` bush or tall grass ·
in the square: `i` lamp · `f` fire · `N` notice board · `O` well · `p` pot or basket · `!` flag

| Place | Tiles (x, y, w, h) |
| --- | --- |
| Homes 1 to 15, each 4 x 3 | (17,10) (29,4) (42,3) (55,3) (67,8) · (76,20) (79,33) (77,46) · (64,52) (52,57) (31,56) (20,51) · (5,45) (4,33) (6,20) |
| **Chowking**, town hall, library, bakery, tavern | (42,17,4,5) · (25,21,4,5) · (30,20,4,4) · (52,20,3,3) · (57,22,4,3) |
| Statue, graveyard gates | (31,49,2,2) · west (63,35) (63,36), east (73,35) (73,36) |
| Market stalls, each 2 x 2 | (49,48) (54,48) (59,48) (64,48) · (50,52) (55,52) (60,52) |
| Spots for seats 1 to 15 | (36,29) (40,27) (44,27) (49,28) (53,29) (56,32) (57,36) (53,39) (49,41) (45,42) (40,42) (36,41) (32,38) (30,35) (32,31) |
| In the centre | Nominator (42,35), nominee (46,35), Storyteller (44,32) |

**Walking, at 5 tiles a second along the paths:** 5 to 8 seconds from a home to the square, at most 10 to your own spot, and at most
17 to any shared building.

**Building it:** the grass and dirt pieces in `TilesetFloor.png` have rounded corners, so Godot can draw these curves by itself from
the map above (terrain painting). Buildings and fences stay straight, as the pack has no slanted ones. Collision follows the tiles.

**Plants and benches (decided):** 78 trees in the town besides the forest, 98 flowers, 121 bushes and tufts of grass.

| Where | What |
| --- | --- |
| Statue garden | Four benches around the statue: (27,49) (34,49) (27,52) (33,52), each 3 x 1. Four trees, two of them large, and flower beds |
| Pond, graveyard | Reeds and four trees · two dead trees and a flower at every grave |
| Homes, shared buildings | A flower bed beside each door · bushes at the corners |
| Everywhere else | Small groups of trees on the grass, with flowers and bushes near the paths |

- Pieces: `TilesetNature.png` and `TilesetFloorDetail.png`. **The pack has no garden bench**, so the long wooden seat in
  `TilesetElement.png` stands in: tiles (2,10) to (4,10).
- Only the lowest row of a tree and the benches block the way. Flowers, bushes and grass can be walked through.
- Behind a tree, people are partly hidden. The tree turns see-through when your own character is behind it.
- Trees don't affect voices. Nothing stands on a path, in front of a door or on a spot in the square.
- `TilesetNature.png` also has these trees in snow, if the town ever gets a winter version.

**Ground (decided):** the lighter grass, with the pack's own tiles. All four sheets put their 47 pieces in the same order, so one
terrain setup in Godot serves them all.

| Ground | Tiles, first one (column, row) |
| --- | --- |
| Grass | `TilesetFloor.png` (0,12), with (1,12) to (4,12), (2,11) and (3,11) mixed in |
| Dirt paths | `TilesetFloor.png` (0,7) |
| Pond | `TilesetWater.png` (0,6), lily pad (11,3) |
| Square, and its orange middle | `Interior/TilesetInteriorFloor.png` (0,12) and (0,6) |

**The square (decided).** Everything stays off the 15 spots and the three places in the centre:

| Thing | Tiles |
| --- | --- |
| Lamps, 1 x 2 | (38,25) (49,25) (57,28) (31,28) (58,38) (30,37) (35,42) (51,42) |
| Fires | (39,34) (50,34) |
| Benches, 3 x 1 | (38,30) (48,30) (38,38) (48,38) |
| Notice board, 3 x 1, and well, 1 x 2 | (43,39) · (34,37) |
| Flags | (41,25) (46,25) (41,44) (47,44) |
| Plant pots, 1 x 2, and baskets, 1 x 1 | (38,28) (51,29) (37,37) (51,37) (53,37) (54,37) (52,38) |

The notice board could show the ready-made announcements and who died last night (suggested).

**Ambience of the phases: a shader, kept for later (decided).** Don't add it yet. Once the game's screens, the town and walking
work, it gets tried in the real game first, and then the moods are decided. One shader, `ambience.gdshader`, lies over the town and
under the screens, so text and buttons keep their colours. Tried in Godot 4.6.3 on a picture of the town: all nine phases work in both
renderers, with almost no difference.

| Phase | Mood |
| --- | --- |
| First Night | Deep purple, thick mist, dark edges |
| Night | Dark blue, thin mist, dark edges |
| Dawn | Pale pink, morning mist, soft sunbeams |
| Talks | Full colours, shadows of clouds passing by |
| Discussion | The same, slightly warmer |
| Nominations | Golden afternoon light |
| Voting | Warmer and darker, the edges close in |
| Execution | Dull red, very dark edges |
| Dusk | Pink and purple, low orange sunbeams |

- **It only follows the phase**, which everyone knows already. It must never react to who wakes, dies or is visited.
- `Ambience` (a node with the shader) listens to the phase, and moves every value to the next mood in about 2 seconds. A constant holds the
  values, with a test that every phase has a mood.
- Mist and clouds stay on the ground when the camera moves. "Fewer animations" makes them stand still, and changes the mood at once.
- No flashing, ever. Inside homes at night the picture is a bit brighter, or people can't see their own room.
- Lobby and end of the game: no mood. The end could get one for the winning side (open).
- Not tested yet: speed on a slow computer in the browser, and people with trouble telling colours apart. The phase's name is always
  on screen, so nobody needs the colours to follow the game.

<details><summary>The shader and its values, as tested</summary>

```glsl
shader_type canvas_item;
// The mood of a phase, laid over the town but under the screens. Every value can be moved from one
// phase to the next, so the town changes slowly instead of all at once.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
// Moved by the script, so it can stand still
uniform float time = 0.0;
// Where the camera is, so mist and clouds stay on the ground instead of on the glass
uniform vec2 camera = vec2(0.0);

uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation : hint_range(0.0, 1.0) = 1.0;
// Darkens the edges of the view
uniform vec4 edge_color : source_color = vec4(0.05, 0.05, 0.12, 1.0);
uniform float edge : hint_range(0.0, 1.0) = 0.0;
uniform vec4 mist_color : source_color = vec4(0.6, 0.7, 0.8, 1.0);
uniform float mist : hint_range(0.0, 1.0) = 0.0;
// Shadows of clouds passing by
uniform float clouds : hint_range(0.0, 1.0) = 0.0;
// Slanted beams of a low sun
uniform vec4 ray_color : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float rays : hint_range(0.0, 1.0) = 0.0;

const float CELL = 2.0;
const float SHADES = 6.0;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

float random(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	float top = mix(random(cell), random(cell + vec2(1.0, 0.0)), part.x);
	float bottom = mix(random(cell + vec2(0.0, 1.0)), random(cell + vec2(1.0, 1.0)), part.x);
	return mix(top, bottom, part.y);
}

// A few flat shades, so that it fits pixel art
float steps(float amount) {
	return floor(amount * SHADES + 0.5) / SHADES;
}

void fragment() {
	vec3 color = texture(screen, SCREEN_UV).rgb;
	vec2 ground = floor((place + camera) / CELL) * CELL;

	// Clouds darken the ground before the colour of the phase goes over it
	float cloud = noise(ground / 150.0 + vec2(time * 0.05, time * 0.02));
	color *= 1.0 - clouds * steps(smoothstep(0.5, 0.75, cloud));

	float light = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(light), color, saturation) * tint;

	float beam = noise(vec2((ground.x + ground.y * 0.7) / 46.0 + time * 0.04, 0.0));
	color += ray_color.rgb * rays * steps(smoothstep(0.45, 0.85, beam));

	vec2 at = ground / 90.0 * vec2(1.0, 2.2);
	float bank = noise(at + vec2(time * 0.06, 0.0)) * 0.6 + noise(at * 2.3 - vec2(time * 0.09, 7.0)) * 0.4;
	color = mix(color, mist_color.rgb, mist * steps(smoothstep(0.35, 0.8, bank)));

	float far = length((UV - 0.5) * vec2(1.5, 1.35));
	COLOR = vec4(mix(color, edge_color.rgb, edge * smoothstep(0.45, 1.05, far)), 1.0);
}
```

```gdscript
	"First night": {tint = Color(0.36, 0.36, 0.70), saturation = 0.55, edge = 0.75, mist = 0.30, mist_color = Color(0.36, 0.34, 0.62)},
	"Night": {tint = Color(0.30, 0.38, 0.64), saturation = 0.50, edge = 0.70, mist = 0.18, mist_color = Color(0.25, 0.34, 0.52)},
	"Dawn": {tint = Color(0.92, 0.82, 0.90), saturation = 0.80, mist = 0.45, mist_color = Color(0.93, 0.86, 0.88), rays = 0.16, ray_color = Color(1.0, 0.80, 0.70)},
	"Talks": {clouds = 0.22},
	"Discussion": {tint = Color(1.0, 0.96, 0.88), clouds = 0.22},
	"Nominations": {tint = Color(1.0, 0.87, 0.70), saturation = 0.95, edge = 0.30, edge_color = Color(0.25, 0.10, 0.05), rays = 0.08},
	"Voting": {tint = Color(0.90, 0.72, 0.62), saturation = 0.80, edge = 0.65, edge_color = Color(0.12, 0.05, 0.08)},
	"Execution": {tint = Color(0.86, 0.50, 0.48), saturation = 0.35, edge = 0.85, edge_color = Color(0.16, 0.02, 0.04), mist = 0.15, mist_color = Color(0.30, 0.10, 0.12)},
	"Dusk": {tint = Color(0.86, 0.62, 0.70), saturation = 0.85, edge = 0.45, edge_color = Color(0.18, 0.08, 0.24), mist = 0.16, mist_color = Color(0.62, 0.44, 0.62), rays = 0.14, ray_color = Color(1.0, 0.55, 0.30)},
```

</details>

**Lights: later, as an addition (decided).** The lamps and fires are only decoration until then. Godot has lights built in: a `PointLight2D` with a soft
round picture goes on each lamp, fire and door. About 32 lights in all.

Off by day, half at dusk, full at night, fading out at dawn. The shader's night then gets darker, as it no longer has to be bright
enough by itself.

- **Light must never give anything away:** every home with a player is lit the same all night, whoever wakes, dies or is visited.
  The Storyteller carries no visible lantern.
- Everyone's name and the screens stay readable, because the interface isn't darkened.
- "Fewer animations" stops the flicker and changes the colour at once. Settings can get "Simple light", with only the colour.
- No shadows from walls or trees at first: they cost the most, mainly in the browser. **Test the speed in the browser early.**

**The Chowking (decided)** is the orange landmark at the head of the square. It's a shared
building like the others. Until it's drawn, two pieces of `TilesetHouse.png` stand in: (400,112,64,48) on top of (400,192,64,32).
Chowking is a real brand: no logo, and ask before using the name in a public release.

**Fences (decided):** the statue garden and the market have a wooden rail fence with three openings each, the graveyard an
iron one with two. Homes 1, 3, 4, 5, 8, 10, 15 have a small fenced flower garden, 4 x 3 tiles, at (13,10) (38,3) (51,3) (72,8) (82,46) (48,57) (2,20).
Fences block the way but not the view, and they are the edge of the voice space. All pieces are in `TilesetHouse.png`.

**Art to draw**

| Must | Size in pixels | Why |
| --- | --- | --- |
| The Chowking | 64 x 80, or larger | The stand-in has the same shape as the town hall |
| Tavern and bakery signs | 16 x 16 each | The pack has none, and the bakery shows a bowl of food |
| Marker for the spots in the square | 32 x 32, one, light grey | The pack has none. The game colours it and adds the number |

| Nice to have | Size in pixels | Until then |
| --- | --- | --- |
| Street lamp | 16 x 32 | A small lantern on a post, which looks a bit like a birdhouse |
| Clock tower, or a clock on the Chowking | 48 x 80, or part of the Chowking | Nothing, though the original game is named after one |
| Garden bench | 48 x 16 | The long wooden seat |
| Empty name board for homes | 32 x 16 | Plain text |
| Two or three more roof colours | 64 x 48 each | Four colours, repeated |

No art needed for: fences, plants, water, paths, statue, stalls, graves, banners, paving and the light itself.

**Voices in shared places (decided):** a shared place may look open, but it is a **confined volume**. People inside
hear only each other, and nobody outside hears them, as in a building (`VOICE-03`). Inside, distance still counts
(`VOICE-01`). The Storyteller's voice still reaches everyone by day (`VOICE-06`).

| Voice space | Where |
| --- | --- |
| Chowking, library, town hall, bakery, tavern, homes | Their rooms inside, any size we want |
| Town square | All `:` tiles, 544 |
| Pond, graveyard | About 190 and 180 tiles |
| Statue garden, market | About 180 and 215 tiles, fence included |

**Entering an area (decided):** a text pops up with its name, such as "Graveyard". Suggested details: it shows at the top for
about 2 seconds, never blocks clicks or walking, and only you see it. It follows the voice spaces above, so it also tells you
that who can hear you has changed. Leaving one for the open shows "Outside". It doesn't repeat when you step back and forth over
the edge. With "Fewer animations" it appears without fading. The minimap keeps showing where you are.

The open places have curved outlines, so they are painted as areas on the map, not stored as boxes. They don't overlap, and
no path runs through them. `VOICE-03` only names buildings today, so the town's plan extends it.

**Areas for the minimap and the Tab list:** each voice space above is an area with its own name. Everything else is "North", "East",
"South" or "West Lane", by the side of the square it's on.

**Pieces, all from files we have:** the houses in `assets/Town/`; the shared buildings, 7 cloth banners, fence and statue in
`TilesetHouse.png`; and 8 waving flags in `Backgrounds/Animated/Flag/`. Seven banners and eight flags make **15 different ones**, one for each home.

**Rooms inside** are separate, not under a roof that disappears, because a home of 4 x 3 tiles has almost no floor. At night the host
doesn't send anyone what happens in someone else's home.

## Still to decide

| Question | Suggested |
| --- | --- |
| The square is wider (28 tiles) than voices reach (10). Can people hear each other during nominations? | Everyone in the square hears everyone then. `VOICE-01` changes for it |
| Do igloos fit in this town? | Leave them out, and recolour two more homes. That has to be done by hand |
| Homes nobody lives in | Dark, without a banner |
| The black flag could look like "this player is dead" | Use another colour |
| Missing from the pack: signs for the tavern and a bakery (it has a bowl of food), an empty name board, a clear marker for the spots | Draw them, or plain text and an existing tile do the job |
