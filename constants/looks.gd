class_name Looks
extends RefCounted

## The characters people can choose from (LOB-09). Each id is the name of its folder.

const FOLDER := "res://assets/Actor/Characters/%s/"
## How big one picture in a [method sheet] is.
const FRAME := Vector2(16, 16)

const ALL: Array[StringName] = [
	&"Boy",
	&"CamouflageGreen",
	&"CamouflageRed",
	&"CaveLion",
	&"CaveLion2",
	&"Cavegirl",
	&"Cavegirl2",
	&"Caveman",
	&"Caveman2",
	&"DemonGreen",
	&"DemonRed",
	&"EggBoy",
	&"EggGirl",
	&"Eskimo",
	&"FighterRed",
	&"FighterWhite",
	&"Flam",
	&"GladiatorBlue",
	&"GoldStatue",
	&"GreenPig",
	&"Hunter",
	&"Inspector",
	&"Knight",
	&"KnightGold",
	&"Lion",
	&"LionBoy",
	&"LionOrange",
	&"LionYellow",
	&"MaskFrog",
	&"MaskGoldRacoon",
	&"MaskRacoon",
	&"Master",
	&"Monk",
	&"Monk2",
	&"Monkey",
	&"MonkeyBoxerBlue",
	&"MonkeyBoxerRed",
	&"NinjaBlue",
	&"NinjaBlue2",
	&"NinjaBomb",
	&"NinjaDark",
	&"NinjaEskimo",
	&"NinjaGray",
	&"NinjaGreen",
	&"NinjaMageBlack",
	&"NinjaMageOrange",
	&"NinjaMasked",
	&"NinjaRed",
	&"NinjaRed2",
	&"NinjaYellow",
	&"Noble",
	&"OldMan",
	&"OldMan2",
	&"OldMan3",
	&"Pig",
	&"Princess",
	&"RedGladiator",
	&"RedNinja3",
	&"RobotCamouflage",
	&"RobotGreen",
	&"RobotGrey",
	&"Samurai",
	&"SamuraiBlue",
	&"Shaman",
	&"ShamanLion",
	&"Skeleton",
	&"SkeletonDemon",
	&"SorcererBlack",
	&"SorcererOrange",
	&"Spirit",
	&"Statue",
	&"Sultan",
	&"Sultan2",
	&"Tengu",
	&"Tengu2",
	&"Vampire",
	&"Villager",
	&"Villager2",
	&"Villager3",
	&"Villager4",
	&"Villager5",
	&"Woman",
]


## The ones that none of [param members] has. Two people never look the same, so that you can tell
## them apart. There are always some left, as a room holds fewer people.
static func not_taken(members: Array[Member]) -> Array[StringName]:
	var taken := members.map(func(m: Member) -> StringName: return m.look)
	return ALL.filter(func(l: StringName) -> bool: return not taken.has(l))


static func portrait(look: StringName) -> Texture2D:
	return load(FOLDER % look + "Faceset.png")


## The pictures of one animation, such as "Idle" or "Walk". Each column is a direction: down, up,
## left and right.
static func sheet(look: StringName, animation: String) -> Texture2D:
	return load(FOLDER % look + "SeparateAnim/%s.png" % animation)
