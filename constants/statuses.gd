class_name Statuses
extends RefCounted

## Temporary effects on a player, held in [member PlayerState.statuses].

## Called "hexed" in rules.md. The ability fails, and any info they get may be false.
const POISONED := &"STATUS_POISONED"
## A Demon's attack can't kill them. Other causes of death still can.
const PROTECTED := &"STATUS_PROTECTED"
