class_name DeathCauses
extends RefCounted

## Why a player died. Passed to [method GameManager.kill] and sent with
## [signal EventBus.player_died].

## The Demon's attack at night. The only cause that protection stops.
const DEMON := &"CAUSE_DEMON"
const EXECUTION := &"CAUSE_EXECUTION"
const REBOUND := &"CAUSE_REBOUND"
const SLAYER := &"CAUSE_SLAYER"
const VIRGIN := &"CAUSE_VIRGIN"
