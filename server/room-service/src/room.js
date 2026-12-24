import { EMPTY_WAIT_MS, HOST_WAIT_MS, MAX_PEOPLE, Reasons, SILENT_MS } from "./config.js";

/**
 * Who is in one room, in join order, and which of them is the host.
 *
 * It only knows people by their identity, a code that says nothing about them, and by the number of
 * their current connection. Names, roles and the game itself never come here (NET-07).
 *
 * It has no Cloudflare code and never looks at the clock, so it can be tested alone. Messages to
 * send are collected in `outbox` as `{ to, message }`, where `to` is a connection number.
 */
export class Room {
	constructor(state) {
		this.state = state;
		this.outbox = [];
	}

	static open(code, now) {
		return new Room({
			code,
			version: null,
			/** In join order: { identity, connection, isOnline } */
			people: [],
			host: null,
			hostGoneAt: null,
			emptySince: now,
			/** Goes up with every new host, so messages meant for an earlier one can be told apart. */
			round: 0,
			lastConnection: 1,
			isClosed: false,
		});
	}

	/**
	 * Someone new, or someone who is back. `round` is the one they host, or 0.
	 * Returns { reason } if they're refused, else { connection, replaced }, where `replaced` is
	 * their old connection if that still looked open.
	 */
	join({ identity, version, round }, now) {
		const s = this.state;
		s.version ??= version;
		if (version !== s.version) {
			return { reason: Reasons.WRONG_VERSION };
		}

		let person = s.people.find((p) => p.identity === identity);
		if (!person) {
			if (this.#online().length >= MAX_PEOPLE) {
				return { reason: Reasons.ROOM_FULL };
			}
			this.#forgetSomeoneAbsent();
			person = { identity, connection: 0, isOnline: false };
			s.people.push(person);
		}

		// Nobody was here to wait for the host, so the wait starts now
		if (this.#online().length === 0 && s.host !== null) {
			s.hostGoneAt = now;
		}

		const replaced = person.isOnline ? person.connection : null;
		s.lastConnection += 1;
		person.connection = s.lastConnection;
		person.isOnline = true;
		s.emptySince = null;

		if (s.host === null) {
			this.#makeHost(person);
		} else if (s.host !== identity) {
			this.#welcome(person);
		} else if (round === s.round) {
			// Only the connection to us was gone, their game still runs
			s.hostGoneAt = null;
			this.#welcome(person);
		} else {
			// They lost the room, for example by restarting. Others still have it
			this.#replaceHost(this.#online().find((p) => p !== person) ?? person);
			if (s.host !== identity) {
				this.#welcome(person);
			}
		}
		return { connection: person.connection, replaced };
	}

	/** This connection is gone. They may come back. */
	drop(connection, now) {
		const person = this.#byConnection(connection);
		if (!person) {
			return;
		}

		person.isOnline = false;
		if (person.identity === this.state.host) {
			this.state.hostGoneAt = now;
		}
		this.#noteIfEmpty(now);
	}

	/** They left on purpose, so nobody waits for them. */
	leave(connection, now) {
		const person = this.#byConnection(connection);
		if (!person) {
			return;
		}

		this.state.people = this.state.people.filter((p) => p !== person);
		if (person.identity === this.state.host) {
			this.state.host = null;
			const [next] = this.#online();
			if (next) {
				this.#makeHost(next);
			}
		}
		this.#noteIfEmpty(now);
	}

	/**
	 * Passes on what two games need to connect directly. Only the host and one other person can be
	 * introduced. Who sent it comes from the connection, never from the message.
	 */
	introduce(connection, { to, round, data }) {
		const sender = this.#byConnection(connection);
		if (!sender || round !== this.state.round) {
			return;
		}

		const isHost = sender.identity === this.state.host;
		const receiver = isHost ? this.#byConnection(to) : this.#host();
		if (receiver?.isOnline && receiver !== sender) {
			this.#send(receiver, { type: "intro", from: connection, round, data });
		}
	}

	/** Drops everyone who has been silent for too long. `lastHeard` gives the time by connection. */
	dropSilent(lastHeard, now) {
		for (const person of this.#online()) {
			const heard = lastHeard(person.connection);
			if (now - heard > SILENT_MS) {
				this.drop(person.connection, heard);
			}
		}
	}

	/** Does what is due by now: finding a new host, or closing the room. */
	tick(now) {
		const s = this.state;
		const [next] = this.#online();
		if (next && s.hostGoneAt !== null && now >= s.hostGoneAt + HOST_WAIT_MS) {
			this.#replaceHost(next);
		}
		if (s.emptySince !== null && now >= s.emptySince + EMPTY_WAIT_MS) {
			s.isClosed = true;
		}
	}

	/** When `tick` has something to do next, or null. */
	nextTick() {
		const { emptySince, hostGoneAt } = this.state;
		if (emptySince !== null) {
			return emptySince + EMPTY_WAIT_MS;
		}
		return hostGoneAt === null ? null : hostGoneAt + HOST_WAIT_MS;
	}

	connections() {
		return this.#online().map((p) => p.connection);
	}

	#online() {
		return this.state.people.filter((p) => p.isOnline);
	}

	#host() {
		return this.state.people.find((p) => p.identity === this.state.host);
	}

	#byConnection(connection) {
		return this.#online().find((p) => p.connection === connection);
	}

	/** The old host goes to the back of the line. */
	#replaceHost(next) {
		const old = this.#host();
		if (old && old !== next) {
			this.state.people = [...this.state.people.filter((p) => p !== old), old];
		}
		this.#makeHost(next);
	}

	#makeHost(person) {
		this.state.host = person.identity;
		this.state.hostGoneAt = null;
		this.state.round += 1;

		// The host first, so they are ready when the others are introduced
		this.#welcome(person);
		this.#online()
			.filter((p) => p !== person)
			.forEach((p) => this.#welcome(p));
	}

	/** Tells someone who they are here, and whether they host. */
	#welcome(person) {
		const { code, host, round } = this.state;
		const message = {
			type: "welcome",
			code,
			round,
			you: person.connection,
			is_host: person.identity === host,
		};
		// A newer welcome replaces one that wasn't sent yet
		this.outbox = this.outbox.filter(
			(o) => o.to !== person.connection || o.message.type !== "welcome",
		);
		this.#send(person, message);
	}

	#send(person, message) {
		this.outbox.push({ to: person.connection, message });
	}

	#noteIfEmpty(now) {
		if (this.#online().length === 0) {
			this.state.emptySince ??= now;
		}
	}

	/** Keeps the list from growing without end. The host may still come back. */
	#forgetSomeoneAbsent() {
		const { people, host } = this.state;
		if (people.length >= MAX_PEOPLE) {
			const gone = people.find((p) => !p.isOnline && p.identity !== host);
			this.state.people = people.filter((p) => p !== gone);
		}
	}
}
