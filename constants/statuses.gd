class_name Statuses
extends RefCounted

## Effects and reminders on a player, like BotC's reminder tokens. Held in
## [member PlayerState.statuses]. Only the host may see them.

## Cleared when a new night starts.
const UNTIL_NIGHT: Array[StringName] = [POISONED, MASTER]

## The ability fails, and any info they get may be false.
const POISONED := &"STATUS_POISONED"
## A Demon's attack can't kill them. Other causes of death still can.
const PROTECTED := &"STATUS_PROTECTED"
## The player the Butler chose. Lasts until the next night.
const MASTER := &"STATUS_MASTER"
## The good player who looks like the Demon to the Fortune Teller. Chosen at setup, and lasts all
## game.
const RED_HERRING := &"STATUS_RED_HERRING"
## Their once-per-game ability is spent, whether or not it worked.
const ABILITY_USED := &"STATUS_ABILITY_USED"
