# BotCh: Town Plan

The design of the town: what is decided, and the layout. It isn't built yet. When it gets built is in
[roadmap.md](roadmap.md), and the rules for movement and voice are in [requirements.md](requirements.md).

## What the town needs

| Wish | How it can work |
| --- | --- |
| **Every house has a banner and shows who lives there** | A banner next to the door, with the player's character and name on it. The game writes those while it runs, so no new art is needed for them |
| **Buildings show their name and who is inside** | A label above the door: "Tavern (3)", and the names when you're close to it or point at it |
| **Q shows all players and where they are** | The player list (`PLAY-24`): press Q once to show it and once to hide it. It has each character, name, dead or alive, and the area, such as "Library" |
| **Minimap with highlighted areas** | Yes, that's possible, and not hard. The town is divided into named areas. The minimap draws them, lights up yours, and shows the characters inside each. Pointing at an area names it |
| **Marked spots in the square** | One for each seat, in seat order. People can walk there themselves. When nominations open, whoever is still outside the square is teleported to their spot. Nominating itself happens on screen |

**What must stay secret:** at night, the list and the minimap show every player at home, and never the Storyteller, or people
could see who is visited (`MOVE-09`).

## The layout

88 x 70 tiles, **with ovals and winding paths instead of straight lines** (decided). The homes are the outer ring, in seat
order. The shared places are around the oval square. A lane winds past all the homes, and seven paths lead from it to the square.
Checked by a script: nothing overlaps or blocks a path, every place can be reached, and the levels only connect at the stairs. One letter below is one tile, and a
character is one tile too (16 x 16 pixels). The checks used two, so there is room to spare.

```
 0 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
 1 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
 2 ^^^^^^^^^^^^^^^^^^^YYWYYWYY.".....YYYY..........YYWWW.%.........YYYY.^^^^^^^^^^^^^^^^^^^
 3 ^^^^^^^^^^^^^^^^..YYYWYYWYY......*YYYY++++cccc..YYWWW.%dddd.++++YYYYY"YY^^^^^^^^^^^^^^^^
 4 ^^^^^^^^^^^^^^....YYWWWWWW...bbbb..YY"+**+cccc!.YYWWW.%dddd!+**+.YYYYWYYY.^^^^^^^^^^^^^^
 5 ^^^^^^^^^^^^..YY.""...."....*bbbb!.YY.++++cccc!.YY....%dddd!++++."YYWWWYYYY.^^^^^^^^^^^^
 6 ^^^^^^^^^^^YY"YY...."YY"YY..*bbbb!*YY*.==============//==="..YY.YYYYWWWW.YY*%^^^^^^^^^^^
 7 ^^^^^^^^^..YYY....YY*YY.YY".*===.====================//=====.YY.YY....."....%..^^^^^^^^^
 8 ^^^^^^^^..."YY....YY....."...========================//========"...eeee.++++%...^^^^^^^^
 9 ^^^^^^^....".".........YY."==========..."........*."=//="========.*eeee!+**+%.YY.^^^^^^^
10 ^^^^^^^......++++aaaa."YY=======.YY.........*....YY.=//=YYYY======*eeee!++++%.YYY^^^^^^^
11 ^^^^^^YYYY.YY+**+aaaa!.=========.YYY..%%%%%%%%%%.YY===%.YYYYYY"============//.YYY.^^^^^^
12 ^^^^^.YYYYYYY++++aaaa!=====YY"===.YY..%..""....%...===%...YYYYYY===========//.YYWYY^^^^^
13 ^^^^^."YY"YY""YY.========YYYYW.==="YY.%...*....%."===.%%%.YY.YYY".=========//.WWWYY^^^^^
14 ^^^^.YYWWWW...YY.=======.YYWWW..===YY.%........%..===...%..*"YY".YY====.....%.WWWW..^^^^
15 ^^^^.YYWWWWYY.....====...YYWWW.YY===..%...CCCC.%"===.YY.%%%....WWYYY===..YY.%.......^^^^
16 ^^^...YYWWYYY"YY.====.YYYYYWW..YY.===.%%..CCCC.%.===.YY...%..".WWWYYY===.YY.%%%%%%%%%^^^
17 ^^^..YYY.YYY..YY====."YYYYWWW..YYYY===..%.CCCC.%.==..YYYY.%%%%.WWWWYY.===YY..........^^^
18 ^^^..YY*"YY."."====.YY....WWW..YYYY*===.%.CCCC.%===..YYYY....%........===YY.ffff..YY.^^^
19 ^^^.........".====YYYYW...."......."===.%"CCCC"%==="....YY"..%%%%%%%...==="*ffff!.YYY^^^
20 ^^++++oooo.."===="YYWWW.......LLLL.YY==.%.===..%===*KKK.YY"........%...==="*ffff!.WYYW^^
21 ^^+**+oooo!.*===YY..WWW..TTTT.LLLL.YY==.%.===."%===.KKK.."....YYYY.%%%%.======="*.WWWW^^
22 ^^++++oooo!.===.YY..."...TTTT.LLLL"..===%%////%%==="KKK".VVVV.YYYY....%========..YYWWW^^
23 ^^....===========..YY."..TTTT"LLLL========////========...VVVV.WWW...."%////%%%...YYY."^^
24 ^^*...============.YY===.TTTT.=========================="VVVV"WWW...===////=.%..""YY..^^
25 ^^%%%%%%%.====.==========TTTT"========i::!::::!::i===========...============*%....""".^^
26 ^^......%..==YY.==================::::i::::::::::i::::=======.========.*.===.%%%%.....^^
27 ^^..&.&.%.===YY,,,===,,,========::::::::::::::::::::::*:==========+++++++===....%.....^^
28 ^^......%"===,",",,,,,,,,=====*i::::::p::::::::::::::::::i======+++,,,,,++==YY..%%%%%%^^
29 ^^.*....%.==",,,,,,,,,,,,"===:*i::::::p::::::::::::p:::::i*===.++,,,,,,,,+==YY........^^
30 ^^%%///%%*==.,,,,,""",,,,.===:::::::::BBB:::::::BBBp:::::::===.+,,,,g*,,,+===YY.YY....^^
31 ^^".///=====.,,,~~~~~",,,===::::::::::::::::::::::::::::::::===+,g*,,,,g*+===YY.YY""YY^^
32 ^^..========.,,~~~~~~~",,===::::::::::::::::::::::::::::::::===+,,,,,,,,,+==="...*..YY^^
33 ^^..nnnn"===.,,~~~~~~~",,===*:::::::::::::::::::::::::::::::===+YY,,,,,,,+===..gggg"."^^
34 ^^"*nnnn!===.,,~~~~~~~~",===:::::::::::f::::::::::f:::::::::===+YY,,,,,,,+===.*gggg!."^^
35 ^^.*nnnn!===.,,~~~~~~~~",===::::::::::::::::::::::::::::::::===,,,,,,,,,,,===.*gggg!..^^
36 ^^..========.,,~~~~~~~~",===::::::::::::::::::::::::::::::::===,,,,,,,,,,,========*...^^
37 ^^..========.,",~~~~~~,,,===*:i:::O::p:::::::::::::p:pp:::::===+,,~~~,,YY+========....^^
38 ^^.....*====.,,",~~~~"",,===::i:::O::pBBB:::::::BBBpp:::::i:===+,,~~~,,YY+====......YY^^
39 ^^WWWWYY.===.,YY,,,,"",,,"===::::::::::::::NNN::::::::::::i===++,,~~~,,,,+===WWWYY..YY^^
40 ^^WWWWYY.===.,YY,,,,,,,,,====:::::::::::::::::::::::::::::*===+,,g*,,,,g*+===WWWYY."YY^^
41 ^^WWWW.."===.,,,,,,,,,========::*:::::::::::::::::::::::::====++,,,,g*,,,+===WWWW".YYY^^
42 ^^."......===.,,,,==============:::i:::::::::::::::i::::=======++,,,,,,,,+===YY.".YYY"^^
43 ^^%%%%%%%%///%%%,=======YY..======:i*::::::::::::::i::======.===++++++++++===YY".YYY".^^
44 ^^........///..%.===."..YY....========*::!::::*!*:========.".====....===..==="...YY...^^
45 ^^...mmmm.===*.%%///%%%.++++,,,+========================,*++++===============.."."....^^
46 ^^..*mmmm!.==....///..%.+,YY,,,+++====================+,,,,,,++=============.hhhh.++++^^
47 ^^YY*mmmm!.=========..%.++YY,,,,,++++++++======*+++++++,,,,,,,++++++++,,====*hhhh!+**+^^
48 ^^YY.===============..%%%+,,,**,,**,,WWW++++==*,,##,,,##,,,##,,,##,,,YY,,===*hhhh!++++^^
49 ^^...=============......%+*BBB,ss,BBBWWW,,,,===,,##,YY##pYY##p,,##,,,YY++=======...YY.^^
50 ^^^..."...======".".....%+,,,,,ss,,,,WWW,,,,===+,,YY,,,,,YY,,,,,,,,,,,,+========...YY^^^
51 ^^^WWYYWW....====..llll.%+,*,**,,**,,,WWW*,,===+,,YY,,,,,,,,,,,+++++++++====.."......^^^
52 ^^^WWYYWW..YY.====*llll!%+,BBB,,,BBBYYWWW++===++,,##,,,##,,,##,+iiii...===YY.%%%%%%%%^^^
53 ^^^WWWWWW..YY..====llll!%+,,**,,,*,*YYWWW+====+,,,##p,,##,,,##p+iiii!.====YY.%.%%%%%%^^^
54 ^^^^YYWWW...".."=====...%+,,,,,,,,,,,,,,++===++,,,,,,,,,,,,,,,,+iiii!====*...%.%...*^^^^
55 ^^^^YYWWYY"YY...*======.%+++++,,,++++++++===.+++++++++++++++++++===.========//.%....^^^^
56 ^^^^^"..YYYYY.YY...====//=.....kkkk...YY===.YYYY...*......YY....============//.%.".^^^^^
57 ^^^^^..".YYYW.YY.YY..==//===..*kkkk!".YY===WYYYY++++jjjj..YYYYY.======.=====//.%%///^^^^
58 ^^^^^^..YYYWWYYYYYY.YY=//======kkkk!....===WWW..+**+jjjj!..YYYY======."."....%.".///^^^^
59 ^^^^^^^.YYYWWYYYY...YY..%===========."..===WWW".++++jjjj!..========.YY.YY.YY.%...^^^^^^^
60 ^^^^^^^".YY."~~~~~~~~~..%...====================================="..YY.YYYYY.%%%%^^^^^^^
61 ^^^^^^^^...""~~~~~~~~~~.%...."..==============================YY.YY....YYYYY....^^^^^^^^
62 ^^^^^^^^^."..~~~~~~~~~~.%%%%%%%%%.*....===================...YYY.YY.YY.YYWYYY..^^^^^^^^^
63 ^^^^^^^^^^^...~~~~~~~~~.........%.......YYYYYYYY.."YYWWWYY..YYYY""..YY..WWWYY^^^^^^^^^^^
64 ^^^^^^^^^^^^..YY.WWYY..YYWWWYY..%%%%%%..YYYYYYYY.."YYWWWYY..YYYY"..."YY"WWWW^^^^^^^^^^^^
65 ^^^^^^^^^^^^^^YY.WWYY"YYYWWWYY.."....%.....YYYYY.YY.WWWW".YY.YY."YYYYYY.".^^^^^^^^^^^^^^
66 ^^^^^^^^^^^^^^^^.WW...YYWWWWYY.......%%%%%.WWWYY.YYYYY..".YYYYY."YYYY.".^^^^^^^^^^^^^^^^
67 ^^^^^^^^^^^^^^^^^^^.........YY"..........%.WWWW.."YYYY..."..YY""...."^^^^^^^^^^^^^^^^^^^
68 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
69 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
```

`a` to `o` homes 1 to 15 · `!` banner · `C` Chowking · `T` town hall · `L` library · `K` bakery · `V` tavern · `#` market stall · `+` fence ·
`g` grave · `~` pond or lake · `&` red gate · `s` statue · `:` square · `=` path · `,` open place · `.` grass · `^` forest ·
`%` cliff · `/` stairs ·
`Y` tree or rock of 2 x 2 · `W` larger tree or rock · `B` bench · `*` flowers · `"` bush or tall grass ·
in the square: `i` lamp · `f` fire · `N` notice board · `O` well · `p` pot or basket · `!` flag

| Place | Tiles (x, y, w, h) |
| --- | --- |
| Homes 1 to 15, each 4 x 3 | (17,10) (29,4) (42,3) (55,3) (67,8) · (76,18) (79,33) (77,46) · (64,52) (52,57) (31,56) (19,51) · (5,45) (4,33) (6,20) |
| **Chowking**, town hall, library, bakery, tavern | (42,15,4,5) · (25,21,4,5) · (30,20,4,4) · (52,20,3,3) · (57,22,4,3) |
| Statue, graveyard gates | (31,49,2,2) · west (63,35) (63,36), east (73,35) (73,36) |
| Market stalls, each 2 x 2 | (49,48) (54,48) (59,48) (64,48) · (50,52) (55,52) (60,52) |
| Spots for seats 1 to 15 | (36,29) (40,27) (44,27) (49,28) (53,29) (56,32) (57,36) (53,39) (49,41) (45,42) (40,42) (36,41) (32,38) (30,35) (32,31) |
| In the centre | Nominator (42,35), nominee (46,35), Storyteller (44,32) |

**Walking, at 5 tiles a second along the paths:** 5 to 8 seconds from a home to the square, at most 10 to your own spot, and at most
17 to any shared building.

**Three levels (decided).** The ground steps down from the north-east to the south-west:

| Level | Where | Homes |
| --- | --- | --- |
| High | North-east, above a grey cliff | 4, 5, 6 |
| Middle | The square, all shared places, and the rest of the homes | 1, 2, 3, 7, 8, 9, 10, 11, 14, 15 |
| Low | South-west, below a brown cliff, with a lake where the water would gather | 12, 13 |

**Hills (decided)** stand on top of those levels:

| Hill | Cliff | What it's for |
| --- | --- | --- |
| Chowking's terrace | Grey | The landmark stands above the square, with a porch in front and wide stairs down |
| Shrine hill, by homes 14 and 15 | Brown | The red gate, at (4,26), 3 x 2. A quiet place to talk |
| Pine lookout, above home 5 | Grey | The highest corner of the town |
| Desert mesa, with a smaller lookout on top | Brown | A quiet place to talk, in the south-east |

| Stairs | Tiles |
| --- | --- |
| Between high and middle | x 71 to 74, y 23 to 24 · sideways: x 53 to 54, y 6 to 10 |
| Between middle and low | x 10 to 12, y 43 to 44 · x 17 to 19, y 45 to 46 · sideways: x 23 to 24, y 56 to 58 |
| Terrace · shrine | x 42 to 45, y 22 to 23 · x 4 to 6, y 30 to 31 |
| Pine lookout | Sideways: x 75 to 76, y 11 to 13 |
| Mesa · its lookout | Sideways: x 76 to 77, y 55 to 57 · x 81 to 83, y 57 to 58 |

- The cliffs are **one tile high**. They block the way, and the stairs are the only crossings.
- **Never put stairs in a corner.** Leave at least two tiles of cliff on both sides of them.
- Pieces, from `TilesetRelief.png`: a hill is the 3 x 3 block from (1,0), and its inner corners are (0,3) (1,3) (0,4) (1,4). Those are
  grey; the brown ones are five rows lower.
- The stairs are the wide ones in `TilesetHouse.png`: grey from (10,19) and sand-coloured from (10,15), each 3 x 3. Repeat the middle
  column for wider stairs, and leave out the middle row, so they are two tiles long. The sideways ones are turned a quarter, with the
  top of the stairs on the right.
- The tops of these cliffs are snow or sand. On grass, use a copy of the sheet with the flat top erased, so the ground shows through.
- Height is only for looks: it changes nothing about voices or walking speed (suggested).
- A lamp beside each set of stairs and along the outer lane, as they are dark at night (suggested).

**Biomes (decided).** Five parts of the town have their own look. The square, the paths and the shops stay the same. Each oval is
given by its middle, and how far it reaches sideways and up or down:

| Biome | Where | What |
| --- | --- | --- |
| Snow | North: oval at (44,1), 33 and 17 | Homes 1 to 5 are igloos. Snowy trees, bushes and grey rocks |
| Pine heights | The high ground that isn't snow | Darker grass, pines and grey rocks |
| Cherry blossom | West: oval at (9,42), 23 and 28, where it isn't snow | Pink trees, patches of pink ground, petals, and the red gate. Homes 12 to 15 |
| Haunted marsh | East: the graveyard, and an oval at (75,34), 16 and 12, below the high ground | Brown ground, dead trees, fog, and a purple pool at (66,37), 3 x 3. Home 7 is an overgrown house |
| Desert | South-east: the market, and an oval at (68,56), 24 and 13 | Orange sand, lighter in the market, with palms, pots, rocks and bones. Homes 8 to 10 are desert houses |

| Ground | Tiles, first one (column, row) |
| --- | --- |
| Snow | `TilesetFloorB.png` (0,0), with a see-through edge |
| Pine heights | `TilesetFloor.png` (11,12), joined to the grass with (3,13) to (5,13) |
| Pink ground | `TilesetFloor.png` (11,5), joined to the grass with (14,6) to (16,6) |
| Marsh | `TilesetFloor.png` (11,19), joined to the grass with (11,20) to (13,20) |
| Desert | `TilesetFloor.png` (0,5), joined to the grass with (0,13) to (2,13). Lighter sand: (0,0) |
| Lake · purple pool | `TilesetWater.png` (0,6) · (13,6) |

The three joining pieces are a straight edge, an inner corner and an outer corner. Turned around, they make every edge.

| House | Piece, in pixels |
| --- | --- |
| Igloos for homes 1 to 5 | `TilesetHouse.png` (0,176) (48,176) (96,176), each 48 x 48. Homes 1 and 4 use the first, 2 and 5 the second, 3 the third |
| Home 7, overgrown | `TilesetVillageAbandoned.png` (176,0,48,48) |
| Home 8, tower | `TilesetDesert.png` (48,0,48,80). It stands on the home's tiles and reaches two higher |
| Home 9, flat roof · home 10, small dome | `TilesetDesert.png` (96,0,64,48) · (0,0,48,48) |
| Market awnings | `TilesetDesert.png` (32,160,32,32) and (64,160,32,32) |
| Red gate | `TilesetHouse.png` (0,80,48,32) |

Homes no longer differ by their roof alone, and two pairs of igloos look the same. Their banners tell them apart.

**Building it:** the grass and dirt pieces in `TilesetFloor.png` have rounded corners, so Godot can draw these curves by itself from
the map above (terrain painting). Buildings and fences stay straight, as the pack has no slanted ones. Collision follows the tiles.

**Plants and benches (decided):** 179 trees and 11 large rocks in the town besides the forest, and about
95 flowers and 160 bushes and tufts of grass.

| Where | What |
| --- | --- |
| Statue garden | Four benches around the statue: (27,49) (34,49) (27,52) (33,52), each 3 x 1. Four trees, two of them large, and flower beds |
| Pond, graveyard | Reeds and a few pink trees · two dead trees and a flower at every grave |
| Homes, shared buildings | A flower bed beside each door · bushes at the corners |
| Everywhere else | Trees in clusters, as described below |

- Pieces: `TilesetNature.png` and `TilesetFloorDetail.png`. **The pack has no garden bench**, so the long wooden seat in
  `TilesetElement.png` stands in: tiles (2,10) to (4,10).
- Only the lowest row of a tree and the benches block the way. Flowers, bushes and grass can be walked through.
- Behind a tree, people are partly hidden. The tree turns see-through when your own character is behind it.
  In a cluster, every tree in front of you does.
- Trees don't affect voices. Nothing stands on a path, in front of a door or on a spot in the square.
- `TilesetNature.png` also has these trees in snow, pink and bare, for the biomes. The palms are in `TilesetDesert.png`.

**Trees grow in clusters (decided),** never in rows or evenly spread:

1. Most clusters have a heart of one or more big trees.
2. Small trees crowd around it and partly overlap, with the odd one of another kind.
3. Sizes vary: a few woods, some medium groups, and little groups of two or three.
4. Open grass lies between the clusters, with a few single trees in it.
5. Bushes and flowers grow at the feet of the clusters.
6. Every tree stands a few pixels off the grid, so each is its own object and not a painted tile.

| Biome | Heart | Around it |
| --- | --- | --- |
| Snow | Big white trees, groups of snowy pines | Round snowy trees, pines, a few rocks |
| Pine heights | Pine groves, large grey rocks | Mostly pines, a few round trees |
| Cherry blossom | Big pink trees | Small pink trees, now and then a green one |
| Haunted marsh | A large dead tree | Dead trees and rocks, kept sparse |
| Desert | Groups of palms | Single palms, brown rocks, dry plants |
| Plain grass | Big green trees, small groves | Round trees and pines |

The forest around the town has patches of one kind of tree instead of stripes, with a big one here and there. Where two biomes
meet, their trees mix.

<details><summary>Where every tree and large rock stands, in pixels from the top left of the map</summary>

| Piece (column, row), size in tiles | Places, top left corner |
| --- | --- |
| `TilesetDesert.png` (10,4), 4 x 3 | (1151,991) |
| `TilesetDesert.png` (10,7), 4 x 3 | (828,1007) |
| `TilesetDesert.png` (10,10), 2 x 2 | (736,893) (800,800) (946,913) (961,1008) (1044,1042) (1073,1040) (1104,768) (1106,1021) (1136,942) (1180,979) (1186,834) |
| `TilesetDesert.png` (12,10), 2 x 2 | (817,1009) (897,1006) (912,784) (928,1042) (931,899) (957,1058) (972,994) (994,1007) (1044,977) (1090,991) (1134,978) (1166,961) (1188,941) (1200,992) (1326,781) |
| `TilesetNature.png` (0,0), 2 x 2 | (62,867) (111,191) (141,914) (172,95) (174,176) (179,239) (190,115) (354,1038) (446,1059) (576,832) (610,893) (641,1008) (674,1009) (692,1024) (702,894) (740,1040) (798,1057) (832,1058) (878,275) (1169,272) (1296,192) |
| `TilesetNature.png` (0,2), 4 x 3 | (381,1026) (1248,194) |
| `TilesetNature.png` (0,5), 4 x 3 | (1234,626) |
| `TilesetNature.png` (0,18), 3 x 3 | (52,818) (94,850) (99,815) (159,911) (275,1025) (323,305) (608,816) |
| `TilesetNature.png` (2,0), 2 x 2 | (96,177) (224,206) (388,254) (492,271) (526,273) (559,319) (703,1010) (718,1027) (740,1010) (852,274) (1024,334) (1056,240) (1073,256) (1172,243) (1244,143) (1246,176) (1261,158) (1292,350) (1316,287) (1328,303) |
| `TilesetNature.png` (3,18), 3 x 3 | (415,258) (685,911) (996,354) |
| `TilesetNature.png` (4,0), 2 x 2 | (1024,528) (1136,592) (1212,446) (1228,477) (1228,674) (1282,627) (1293,691) (1314,673) (1325,653) (1340,639) (1345,610) (1346,493) |
| `TilesetNature.png` (4,2), 4 x 3 | (686,1043) |
| `TilesetNature.png` (6,8), 2 x 2 | (172,878) (316,290) (352,255) (372,1027) (399,239) (449,1023) (786,1040) (988,336) (1313,371) |
| `TilesetNature.png` (6,18), 3 x 3 | (318,31) (369,29) (434,205) |
| `TilesetNature.png` (8,0), 2 x 2 | (225,79) (1027,32) (1138,67) |
| `TilesetNature.png` (8,2), 4 x 3 | (1090,66) |
| `TilesetNature.png` (8,5), 4 x 3 | (782,34) |
| `TilesetNature.png` (9,18), 3 x 3 | (592,768) |
| `TilesetNature.png` (10,0), 2 x 2 | (290,112) (291,48) (388,99) (430,192) (531,159) (543,32) (561,50) (561,208) (851,243) (927,163) (932,195) (979,206) (980,93) (996,194) (1036,46) (1056,29) (1057,81) (1075,46) (1123,45) |
| `TilesetNature.png` (12,0), 2 x 2 | (306,34) (339,95) (352,35) (367,145) (402,34) (404,207) (559,81) (575,35) (768,33) (770,67) (782,158) (900,157) (1022,97) (1167,79) |
| `TilesetNature.png` (12,2), 4 x 3 | (30,624) (110,226) |
| `TilesetNature.png` (13,8), 2 x 2 | (988,973) |
| `TilesetNature.png` (14,0), 2 x 2 | (34,749) (77,817) (79,272) (80,222) (92,627) (99,258) (128,927) (129,880) (141,947) (146,271) (157,896) (160,254) (176,831) (206,418) (208,925) (220,894) (222,254) (223,1026) (224,622) (240,930) (252,335) (272,915) (285,303) (304,1026) (307,366) (323,928) (387,690) (416,736) |
| `TilesetNature.png` (15,10), 2 x 2 | (974,1042) (979,915) (1089,941) |
| `TilesetNature.png` (15,14), 2 x 2 | (492,240) (541,178) (964,178) (1038,226) (1277,479) |
| `TilesetNature.png` (16,0), 2 x 2 | (132,179) (164,190) (892,306) |
| `TilesetNature.png` (17,14), 4 x 3 | (1006,239) (1315,317) |

</details>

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

**The Chowking (decided)** is the orange landmark at the head of the square, on its own terrace. It's a shared
building like the others. Until it's drawn, two pieces of `TilesetHouse.png` stand in: (400,112,64,48) on top of (400,192,64,32).
Chowking is a real brand: no logo, and ask before using the name in a public release.

**Fences (decided):** the statue garden and the market have a wooden rail fence with three openings each, the graveyard an
iron one with two. Homes 1, 3, 4, 5, 8, 10, 15 have a small fenced flower garden, 4 x 3 tiles, at (13,10) (38,3) (60,3) (72,8) (82,46) (48,57) (2,20).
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
| Two or three more roof colours | 64 x 48 each | Four colours, repeated on six homes |
| Sideways stairs | 32 x 48 or taller, grey and sand | The front stairs, turned a quarter |

Small edit: a copy of `TilesetRelief.png` without the flat tops, for the cliffs on grass.

No art needed for: fences, plants, water, paths, statue, stalls, graves, banners, paving and the light itself.

**Voices in shared places (decided):** a shared place may look open, but it is a **confined volume**. People inside
hear only each other, and nobody outside hears them, as in a building (`VOICE-03`). Inside, distance still counts
(`VOICE-01`). The Storyteller's voice still reaches everyone by day (`VOICE-06`).

| Voice space | Where |
| --- | --- |
| Chowking, library, town hall, bakery, tavern, homes | Their rooms inside, any size we want |
| Town square | All `:` tiles, 544 |
| Pond, graveyard | About 180 tiles each |
| Statue garden, market | About 180 and 215 tiles, fence included |

**Entering an area (decided):** a text pops up with its name, such as "Graveyard". Suggested details: it shows at the top for
about 2 seconds, never blocks clicks or walking, and only you see it. It follows the voice spaces above, so it also tells you
that who can hear you has changed. Leaving one for the open shows "Outside". It doesn't repeat when you step back and forth over
the edge. With "Fewer animations" it appears without fading. The minimap keeps showing where you are.

The open places have curved outlines, so they are painted as areas on the map, not stored as boxes. They don't overlap, and
no path runs through them. `VOICE-03` only names buildings today, so the town's plan extends it.

**Areas for the minimap and the player list:** each voice space above is an area with its own name. Everything else is "North", "East",
"South" or "West Lane", by the side of the square it's on.

**Pieces, all from files we have:** the houses in `assets/Town/`; the igloos, desert houses and overgrown house named above; the shared buildings, 7 cloth banners, fence and statue in
`TilesetHouse.png`; and 8 waving flags in `Backgrounds/Animated/Flag/`. Seven banners and eight flags make **15 different ones**, one for each home.

**Rooms inside** are separate, not under a roof that disappears, because a home of 4 x 3 tiles has almost no floor. At night the host
doesn't send anyone what happens in someone else's home.

**How to build the rooms (suggested):** each room is its own `.tscn` file, so it's easy to design. All of them are placed on the
same big map as the town, far away from it, where no camera can see them. Nobody loads another scene, because the host needs every
room at once, and positions and voices are easier to keep in step.

1. You walk into a door, and your game asks the host.
2. The host checks that you may enter, notes which room you're in, and moves you to just inside its door.
3. The screen fades briefly, the camera stays within the room, and its name pops up. With "Fewer animations" there is no fade.
4. Walking out puts you back in front of the same building.

| Room | Size inside, to start with |
| --- | --- |
| Home | About 10 x 8 tiles, for the player and the Storyteller |
| Shared building | About 20 x 14 tiles, enough for 15 players and the Storyteller, who don't block each other (`MOVE-03`) |

Being far away on the map hides nothing by itself, because a modified game can read whatever it's sent. So at night the host sends
positions and voices in a home only to the people who may know them (`MOVE-09`, `VOICE-05`).

## Still to decide

| Question | Suggested |
| --- | --- |
| The square is wider (28 tiles) than voices reach (10). Can people hear each other during nominations? | Everyone in the square hears everyone then. `VOICE-01` changes for it |
| Should the shrine hill and the two lookouts be voice areas of their own? | Yes, with a name each. Until then they count as outside |
| Homes nobody lives in | Dark, without a banner |
| The black flag could look like "this player is dead" | Use another colour |
| Missing from the pack: signs for the tavern and a bakery (it has a bowl of food), an empty name board, a clear marker for the spots | Draw them, or plain text and an existing tile do the job |
