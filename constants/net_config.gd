class_name NetConfig
extends RefCounted

## How the game reaches the room service. How rooms behave is in server/room-service/src/config.js.

## Where the room service is online. To use one on this computer, see server/room-service/README.md.
const SERVICE_URL := "wss://botch-rooms.alg-wrdo13.workers.dev"
## Raise it whenever older games couldn't play with this one any more (NET-10).
const VERSION := "1"

## The service counts someone as gone after 15 seconds of silence.
const PING_SECONDS := 5.0
## How long the service may take to answer.
const CONNECT_SECONDS := 10.0
## The wait before trying again, both to reach the service and to find the host.
const RETRY_SECONDS := 5.0
## Longer than it takes to notice a lost host and choose a new one (NET-08).
const GIVE_UP_SECONDS := 60.0
