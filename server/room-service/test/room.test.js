import "./setup.js";
import assert from "node:assert/strict";
import { test } from "node:test";
import { makeCode, openWithFreeCode, readCode } from "../src/codes.js";
import { Reasons } from "../src/config.js";
import { Keeper, REPLACED, SILENT } from "../src/keeper.js";

const CODE = "ABC234";
const SECOND = 1000;

/** A room with a clock we move by hand, and people whose messages we can look at. */
class Table {
	constructor() {
		this.now = 0;
		this.sockets = [];
		this.saved = null;
		this.nextTick = null;
		this.keeper = new Keeper(this.env());
	}

	env() {
		return {
			sockets: () => this.sockets,
			iceServers: async () => [],
			save: async (state, nextTick) => {
				this.saved = state && structuredClone(state);
				this.nextTick = nextTick;
			},
		};
	}

	static async withPeople(...names) {
		const table = new Table();
		await table.keeper.open(CODE, 0);
		for (const name of names) table[name] = await table.join(name);
		return table;
	}

	async join(name, { version = "1", round = 0 } = {}) {
		const socket = {
			name,
			connection: null,
			lastHeard: Infinity,
			inbox: [],
			closedWith: null,
			reason: undefined,
			send: (text) => socket.inbox.push(JSON.parse(text)),
			close: (code, reason) => {
				socket.closedWith = code;
				socket.reason = reason;
				this.sockets = this.sockets.filter((s) => s !== socket);
			},
		};
		this.sockets.push(socket);
		await this.send(socket, { type: "hello", identity: identity(name), version, round });
		return socket;
	}

	send(socket, message) {
		return this.keeper.receive(socket, JSON.stringify(message), this.now);
	}

	leave(socket) {
		return this.send(socket, { type: "leave" });
	}

	async drop(socket) {
		this.sockets = this.sockets.filter((s) => s !== socket);
		await this.keeper.closed(socket, this.now);
	}

	/** Time passes, and the room is woken whenever it asked for it, as Cloudflare does. */
	async wait(seconds) {
		const end = this.now + seconds * SECOND;
		while (this.nextTick !== null && this.nextTick <= end) {
			this.now = Math.max(this.now, this.nextTick);
			this.nextTick = null;
			await this.keeper.tick(this.now);
		}
		this.now = end;
	}

	/** The names of everyone who thinks they host. */
	hosts() {
		return this.sockets.filter((s) => welcome(s)?.is_host).map((s) => s.name);
	}
}

const identity = (name) => Buffer.from(name.padEnd(32, "-")).toString("hex");
const welcome = (socket) => socket.inbox.filter((m) => m.type === "welcome").at(-1);
const refusal = (socket) => socket.reason;
const intros = (socket) => socket.inbox.filter((m) => m.type === "intro");

test("UT-ROOM-01 codes are 6 characters without look-alikes", () => {
	for (let i = 0; i < 1000; i++) assert.match(makeCode(), /^[2-9A-HJKMNP-Z]{6}$/);
});

test("UT-ROOM-02 a code in use is not given out again", async () => {
	const table = await Table.withPeople("ana");
	const codes = [CODE, CODE, "XYZ789"];
	const opened = await openWithFreeCode(
		async (code) => {
			const keeper = code === CODE ? table.keeper : new Keeper(table.env());
			return (await keeper.open(code, 0)) ? code : null;
		},
		() => codes.shift(),
	);
	assert.equal(opened, "XYZ789");
	assert.deepEqual(table.hosts(), ["ana"]);
});

test("UT-ROOM-03 lowercase letters and spaces are fine", () => {
	assert.equal(readCode(" abc 234 "), CODE);
	assert.equal(readCode("abc-234"), CODE);
});

test("UT-ROOM-04 unknown and closed codes", async () => {
	for (const typed of ["", "ABC23", "ABC2340", "ABC23O", "../../"]) assert.equal(readCode(typed), "");

	const table = new Table();
	assert.equal(refusal(await table.join("ana")), Reasons.ROOM_NOT_FOUND);
	await table.keeper.open(CODE, 0);
	await table.wait(61);
	assert.equal(refusal(await table.join("ana")), Reasons.ROOM_NOT_FOUND);
});

test("UT-ROOM-05 the 27th person", async () => {
	const names = Array.from({ length: 26 }, (_, i) => `p${i}`);
	const table = await Table.withPeople(...names);
	assert.equal(refusal(await table.join("late")), Reasons.ROOM_FULL);

	// Someone dropped, so there's space. When they come back, it's full
	await table.drop(table.p5);
	assert.ok(welcome(await table.join("late")));
	assert.equal(refusal(await table.join("p5")), Reasons.ROOM_FULL);
	assert.ok(welcome(await table.join("p6")), "someone already here can always return");
});

test("UT-ROOM-06 a different version", async () => {
	const table = await Table.withPeople("ana");
	assert.equal(refusal(await table.join("ben", { version: "2" })), Reasons.WRONG_VERSION);
	await table.leave(table.ana);
	assert.equal(refusal(await table.join("ben", { version: "2" })), Reasons.WRONG_VERSION);
});

test("UT-ROOM-07 the host leaves", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	await table.leave(table.ana);
	await table.drop(table.ana);
	assert.deepEqual(table.hosts(), ["ben"]);
	assert.equal(welcome(table.ben).code, CODE);
	assert.equal(welcome(table.cat).round, welcome(table.ben).round);
	assert.ok(welcome(table.cat).round > welcome(table.ana).round);
});

test("UT-ROOM-08 the host drops and is back within 45 seconds", async () => {
	const table = await Table.withPeople("ana", "ben");
	const { round } = welcome(table.ana);
	await table.drop(table.ana);
	await table.wait(44);
	table.ana = await table.join("ana", { round });
	await table.wait(60);
	assert.deepEqual(table.hosts(), ["ana"]);
	assert.equal(welcome(table.ana).round, round);
	assert.equal(table.ben.inbox.length, 1, "nobody else noticed");
});

test("UT-ROOM-09 the host is gone for longer", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	const { round } = welcome(table.ana);
	await table.drop(table.ana);
	await table.wait(44);
	assert.deepEqual(table.hosts(), []);
	await table.wait(1);
	assert.deepEqual(table.hosts(), ["ben"]);

	// Back as an ordinary person, last in line
	table.ana = await table.join("ana", { round });
	assert.deepEqual(table.hosts(), ["ben"]);
	await table.leave(table.ben);
	assert.equal(welcome(table.cat).is_host, true);
	assert.equal(welcome(table.ana).is_host, false);
});

test("UT-ROOM-10 the next person has dropped too", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	await table.drop(table.ben);
	await table.leave(table.ana);
	assert.equal(welcome(table.cat).is_host, true);
});

test("UT-ROOM-11 two hosts leave one after the other", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	await table.leave(table.ana);
	await table.leave(table.ben);
	assert.equal(welcome(table.cat).is_host, true);
});

test("UT-ROOM-12 someone leaves and joins again", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	await table.leave(table.ben);
	await table.drop(table.ben);
	table.ben = await table.join("ben");
	await table.leave(table.ana);
	assert.equal(welcome(table.cat).is_host, true);
	assert.equal(welcome(table.ben).is_host, false);
});

test("UT-ROOM-13 returning with the right identity and with another", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	await table.drop(table.ben);
	await table.join("bem");
	table.ben = await table.join("ben");
	await table.leave(table.ana);
	assert.deepEqual(table.hosts().filter((n) => n !== "ana"), ["ben"], "kept their place in line");

	for (const wrong of [undefined, 5, "", "x".repeat(64), { a: 1 }]) {
		const socket = await table.join("tmp");
		socket.connection = null;
		await table.send(socket, { type: "hello", identity: wrong, version: "1" });
		assert.equal(refusal(socket), Reasons.BAD_REQUEST);
	}
});

test("UT-ROOM-14 returning while the old connection still looks open", async () => {
	const table = await Table.withPeople("ana", "ben");
	const old = table.ben;
	table.ben = await table.join("ben");
	assert.equal(old.closedWith, REPLACED);
	assert.notEqual(welcome(table.ben).you, welcome(old).you);

	// Hearing about the old one now must not make them look gone
	await table.keeper.closed(old, table.now);
	await table.leave(table.ana);
	assert.equal(welcome(table.ben).is_host, true);
});

test("UT-ROOM-15 introductions only go between the host and one person", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	const { round, you } = welcome(table.ben);
	const cat = welcome(table.cat).you;
	const data = { sdp: "x" };

	// Whatever they claim, it goes to the host, from who they really are
	await table.send(table.ben, { type: "intro", to: cat, from: cat, round, data });
	assert.deepEqual(intros(table.ana), [{ type: "intro", from: you, round, data }]);
	assert.deepEqual(intros(table.cat), []);

	await table.send(table.ana, { type: "intro", to: you, round, data });
	assert.equal(intros(table.ben).length, 1);

	// Someone who isn't here, an earlier host's round, and someone who never joined
	await table.send(table.ana, { type: "intro", to: 999, round, data });
	await table.send(table.ana, { type: "intro", to: you, round: round - 1, data });
	const stranger = await table.join("dan", { version: "2" });
	await table.send(stranger, { type: "intro", to: you, round, data });
	assert.equal(intros(table.ben).length, 1);
	assert.equal(intros(table.ana).length, 1);
});

test("UT-ROOM-16 everyone is gone", async () => {
	const table = await Table.withPeople("ana", "ben");
	const { round } = welcome(table.ana);
	await table.drop(table.ben);
	await table.drop(table.ana);
	await table.wait(59);
	table.ana = await table.join("ana", { round });
	assert.deepEqual(table.hosts(), ["ana"]);
	await table.wait(300);
	assert.notEqual(table.saved, null);

	await table.drop(table.ana);
	await table.wait(60);
	assert.equal(table.saved, null);
	assert.equal(refusal(await table.join("ana", { round })), Reasons.ROOM_NOT_FOUND);
});

test("UT-ROOM-17 the host's computer loses power, so the connection still looks open", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	table.ana.lastHeard = 0;
	table.now = 16 * SECOND;
	await table.drop(table.cat);
	table.cat = await table.join("cat");
	await table.wait(28);
	assert.equal(welcome(table.ben).is_host, false);
	await table.wait(1);
	assert.equal(welcome(table.ben).is_host, true, "45 seconds after they were last heard");
});

test("UT-ROOM-18 the host restarts their game", async () => {
	const table = await Table.withPeople("ana", "ben");
	await table.drop(table.ana);
	await table.wait(5);
	table.ana = await table.join("ana");
	assert.equal(welcome(table.ben).is_host, true, "ben still has the room, ana doesn't");
	assert.equal(welcome(table.ana).is_host, false);

	// Alone, they just host again
	await table.leave(table.ben);
	const { round } = welcome(table.ana);
	await table.drop(table.ana);
	table.ana = await table.join("ana");
	assert.equal(welcome(table.ana).is_host, true);
	assert.ok(welcome(table.ana).round > round);
});

test("UT-ROOM-19 the service was down and everyone comes back, the host last", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	const { round } = welcome(table.ana);
	table.sockets = [];
	table.now = 3600 * SECOND;
	table.keeper = new Keeper(table.env(), structuredClone(table.saved));
	await table.keeper.dropMissing(table.now);
	await table.wait(30);

	table.ben = await table.join("ben");
	table.cat = await table.join("cat");
	await table.wait(10);
	table.ana = await table.join("ana", { round });
	await table.wait(60);
	assert.deepEqual(table.hosts(), ["ana"]);
	assert.equal(welcome(table.ben).round, round, "their game goes on");
});

test("UT-ROOM-20 messages that make no sense", async () => {
	const table = await Table.withPeople("ana", "ben");
	const nonsense = ["", "{", "null", "5", "[]", "{}", '{"type":"intro"}', "x".repeat(40_000)];
	for (const text of [...nonsense, new ArrayBuffer(8)]) {
		await table.keeper.receive(table.ben, text, 0);
	}
	assert.deepEqual(table.hosts(), ["ana"]);
	assert.equal(table.ana.inbox.length, 1);
});

test("UT-ROOM-21 the others reconnect at the same moment while the host is away", async () => {
	for (const [names, isSilent] of [[["ben"], false], [["ben", "cat"], false], [["ben"], true]]) {
		const table = await Table.withPeople("ana", ...names);
		const { round } = welcome(table.ana);
		// Their connection may still look open, as when their internet fails
		if (isSilent) table.ana.lastHeard = 0;
		else await table.drop(table.ana);

		// Their games try again every 5 seconds, so the room is empty for a blink each time
		for (let i = 0; i < 8; i++) {
			await table.wait(5);
			for (const name of names) await table.drop(table[name]);
			for (const name of names) table[name] = await table.join(name, { round });
		}
		await table.wait(4);
		assert.deepEqual(table.hosts(), []);
		await table.wait(1);
		assert.deepEqual(table.hosts(), ["ben"]);
	}
});

test("UT-ROOM-22 a host who was silent for too long hears about it", async () => {
	const table = await Table.withPeople("ana", "ben", "cat");
	const { round } = welcome(table.ana);
	table.ana.lastHeard = 0;
	table.now = 16 * SECOND;
	await table.drop(table.cat);
	table.cat = await table.join("cat");
	assert.equal(table.ana.closedWith, SILENT, "so their game knows that it has to come back");
	assert.equal(table.ben.closedWith, null);

	// In time, they still host. Hearing about the old connection late changes nothing
	const old = table.ana;
	table.ana = await table.join("ana", { round });
	await table.keeper.closed(old, table.now);
	await table.wait(60);
	assert.deepEqual(table.hosts(), ["ana"]);

	// Too late, they join as an ordinary person, so there are never two hosts
	table.ana.lastHeard = table.now - 16 * SECOND;
	await table.drop(table.cat);
	table.cat = await table.join("cat");
	await table.wait(30);
	table.ana = await table.join("ana", { round });
	assert.deepEqual(table.hosts(), ["ben"]);
});
