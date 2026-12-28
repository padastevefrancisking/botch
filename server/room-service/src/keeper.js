import { MAX_MESSAGE_LENGTH, Reasons } from "./config.js";
import { Room } from "./room.js";

/** Close codes. The game doesn't try to reconnect after the first two. */
export const REFUSED = 4000;
export const REPLACED = 4001;
export const SILENT = 4002;

/**
 * Runs one room: reads what people send, and sends what the room answers. Knows no Cloudflare code
 * either, so the local server for tests uses it too.
 *
 * `env` provides:
 * - `sockets()`: every open socket, each with `connection` (null before they joined), `lastHeard`,
 *   `send(text)` and `close(code, reason)`
 * - `iceServers()`: how the games can find each other, and the relay
 * - `save(state, nextTick)`: keeps the state and calls `tick` at that time. Null clears either
 */
export class Keeper {
	constructor(env, state = null) {
		this.env = env;
		this.room = state ? new Room(state) : null;
	}

	/** Opens the room. Returns false if there already is one, so the code is taken. */
	async open(code, now) {
		if (this.room) {
			return false;
		}
		this.room = Room.open(code, now);
		await this.#finish(null);
		return true;
	}

	async receive(socket, text, now) {
		const message = readMessage(text);
		if (!message) {
			return;
		}

		if (message.type === "hello" && socket.connection === null) {
			await this.#join(socket, message, now);
		} else if (message.type === "intro" && socket.connection !== null) {
			this.room?.introduce(socket.connection, message);
			this.#flush([]);
		} else if (message.type === "leave" && socket.connection !== null) {
			await this.#change((room) => room.leave(socket.connection, now));
		}
	}

	async closed(socket, now) {
		if (socket.connection !== null) {
			await this.#change((room) => room.drop(socket.connection, now));
		}
	}

	async tick(now) {
		await this.#change((room) => {
			this.#dropSilent(now);
			room.tick(now);
		});
	}

	/** After a restart, some sockets the room still counts on may be gone. */
	async dropMissing(now) {
		const open = this.env.sockets().map((s) => s.connection);
		await this.#change((room) => {
			for (const connection of room.connections()) {
				if (!open.includes(connection)) {
					room.drop(connection, now);
				}
			}
		});
	}

	async #join(socket, message, now) {
		if (!isIdentity(message.identity) || typeof message.version !== "string") {
			refuse(socket, Reasons.BAD_REQUEST);
			return;
		}

		// Everything after this happens in one go, so nobody hears things in the wrong order
		const ice = this.room && (await this.env.iceServers());
		if (!this.room) {
			refuse(socket, Reasons.ROOM_NOT_FOUND);
			return;
		}

		this.#dropSilent(now);
		const { reason, connection, replaced } = this.room.join(message, now);
		if (reason) {
			refuse(socket, reason);
			return;
		}

		for (const old of this.env.sockets()) {
			if (replaced !== null && old.connection === replaced) {
				old.close(REPLACED);
			}
		}
		socket.connection = connection;
		await this.#finish(ice);
	}

	async #change(change) {
		if (!this.room) {
			return;
		}
		const ice = await this.env.iceServers();
		if (this.room) {
			change(this.room);
			await this.#finish(ice);
		}
	}

	#dropSilent(now) {
		const sockets = new Map(this.env.sockets().map((s) => [s.connection, s]));
		const lastHeard = (connection) => sockets.get(connection)?.lastHeard ?? now;
		for (const connection of this.room.dropSilent(lastHeard, now)) {
			// If their game still runs, this makes it come back. Otherwise a host who was replaced
			// would never know
			sockets.get(connection)?.close(SILENT);
		}
	}

	async #finish(ice) {
		this.#flush(ice);
		if (this.room.state.isClosed) {
			this.room = null;
		}
		await this.env.save(this.room?.state ?? null, this.room?.nextTick() ?? null);
	}

	#flush(ice) {
		const sockets = new Map(this.env.sockets().map((s) => [s.connection, s]));
		for (const { to, message } of this.room?.outbox.splice(0) ?? []) {
			const extra = message.type === "welcome" ? { ice } : {};
			sockets.get(to)?.send(JSON.stringify({ ...message, ...extra }));
		}
	}
}

/** Hangs up, and says why with it. A message just before hanging up may never be read. */
export function refuse(socket, reason) {
	socket.close(REFUSED, reason);
}

function readMessage(text) {
	if (typeof text !== "string" || text.length > MAX_MESSAGE_LENGTH) {
		return null;
	}
	try {
		const message = JSON.parse(text);
		return message !== null && typeof message === "object" ? message : null;
	} catch {
		return null;
	}
}

function isIdentity(identity) {
	return typeof identity === "string" && /^[0-9a-f]{64}$/.test(identity);
}
