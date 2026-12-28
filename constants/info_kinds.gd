class_name InfoKinds
extends RefCounted

## Which kind of [Info] a view holds, so the client knows how to read it. See [method Info.kind].

## "N of these players are the ___." See [CountInfo].
const COUNT := &"INFO_COUNT"
## "This player is the ___." See [IdentityInfo].
const IDENTITY := &"INFO_IDENTITY"
## "One of these players is the ___." See [OneOfInfo].
const ONE_OF := &"INFO_ONE_OF"

## "N pairs of neighbours are the ___." See [PairInfo].
const PAIR := &"INFO_PAIR"

## "Is any of these players the ___?" See [YesNoInfo].
const YES_NO := &"INFO_YES_NO"

## Every player's role and statuses, for the Spy. See [GrimoireInfo].
const GRIMOIRE := &"INFO_GRIMOIRE"

## Who is evil, and the Demon's bluffs. See [EvilInfo].
const EVIL := &"INFO_EVIL"
