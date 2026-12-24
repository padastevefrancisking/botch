import { DurableObject } from "cloudflare:workers";
import { openWithFreeCode, readCode } from "./codes.js";
import { Reasons } from "./config.js";
import { Keeper, refuse } from "./keeper.js";

const STUN_ONLY = [{ urls: ["stun:stun.cloudflare.com:3478"] }];
const RELAY_SECONDS = 6 * 60 * 60;

/** `/host` opens a room, and `/join/<code>` goes to one. Both only accept WebSockets. */
export default {
	async fetch(request, env) {
		if (request.headers.get("Upgrade") !== "websocket") {
			return new Response("botch room service");
		}

		const { pathname } = new URL(request.url);
		if (pathname === "/host") {
			return openWithFreeCode(async (code) => {
				const answer = await findRoom(env, code).fetch(
					new Request(`https://room/host/${code}`, request),
				);
				return answer.status === 409 ? null : answer;
			});
		}

		if (pathname.startsWith("/join/")) {
			const code = readCode(decodeURIComponent(pathname.slice("/join/".length)));
			if (code === "") {
				return refuseAtTheDoor();
			}
			return findRoom(env, code).fetch(new Request("https://room/join", request));
		}
		return new Response("Not found", { status: 404 });
	},
};

function findRoom(env, code) {
	return env.ROOMS.get(env.ROOMS.idFromName(code));
}

/** One room. Cloudflare may put it to sleep and wake it again at any time, even with people in it. */
export class RoomObject extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));

		this.relay = null;
		ctx.blockConcurrencyWhile(async () => {
			const state = await ctx.storage.get("room");
			this.keeper = new Keeper(
				{
					sockets: () => ctx.getWebSockets().map((ws) => new Socket(ctx, ws)),
					iceServers: () => this.iceServers(),
					save: (newState, nextTick) => this.save(newState, nextTick),
				},
				state ?? null,
			);
			await this.keeper.dropMissing(Date.now());
		});
	}

	async fetch(request) {
		const { pathname } = new URL(request.url);
		if (pathname.startsWith("/host/")) {
			const isOpen = await this.keeper.open(pathname.slice("/host/".length), Date.now());
			if (!isOpen) {
				return new Response(null, { status: 409 });
			}
		}

		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		new Socket(this.ctx, server).connection = null;
		return new Response(null, { status: 101, webSocket: client });
	}

	async webSocketMessage(ws, message) {
		await this.keeper.receive(new Socket(this.ctx, ws), message, Date.now());
	}

	async webSocketClose(ws) {
		const socket = new Socket(this.ctx, ws);
		await this.keeper.closed(socket, Date.now());
		socket.close(1000);
	}

	async webSocketError(ws) {
		await this.keeper.closed(new Socket(this.ctx, ws), Date.now());
	}

	async alarm() {
		await this.keeper.tick(Date.now());
	}

	async save(state, nextTick) {
		if (state === null) {
			await this.ctx.storage.deleteAlarm();
			await this.ctx.storage.deleteAll();
			return;
		}

		await this.ctx.storage.put("room", state);
		if (nextTick === null) {
			await this.ctx.storage.deleteAlarm();
		} else {
			await this.ctx.storage.setAlarm(nextTick);
		}
	}

	/** Passes for the relay, if it's set up. They run out, so the key itself never leaves here. */
	async iceServers() {
		const { TURN_KEY_ID: id, TURN_KEY_SECRET: secret } = this.env;
		if (!id || !secret) {
			return STUN_ONLY;
		}
		if (this.relay && Date.now() < this.relay.renewAt) {
			return this.relay.servers;
		}

		try {
			const answer = await fetch(
				`https://rtc.live.cloudflare.com/v1/turn/keys/${id}/credentials/generate-ice-servers`,
				{
					method: "POST",
					headers: { Authorization: `Bearer ${secret}`, "Content-Type": "application/json" },
					body: JSON.stringify({ ttl: RELAY_SECONDS }),
				},
			);
			if (!answer.ok) {
				throw new Error(`The relay answered ${answer.status}`);
			}
			const { iceServers } = await answer.json();
			this.relay = { servers: iceServers, renewAt: Date.now() + (RELAY_SECONDS * 1000) / 2 };
			return iceServers;
		} catch (error) {
			// Most people can still connect directly
			console.error(error);
			return STUN_ONLY;
		}
	}
}

/** What `Keeper` needs from a WebSocket. The connection number survives sleeping. */
class Socket {
	constructor(ctx, ws) {
		this.ctx = ctx;
		this.ws = ws;
	}

	get connection() {
		return this.ws.deserializeAttachment()?.connection ?? null;
	}

	set connection(connection) {
		this.ws.serializeAttachment({ connection, since: Date.now() });
	}

	get lastHeard() {
		const pinged = this.ctx.getWebSocketAutoResponseTimestamp(this.ws)?.getTime() ?? 0;
		return Math.max(pinged, this.ws.deserializeAttachment()?.since ?? 0);
	}

	send(text) {
		try {
			this.ws.send(text);
		} catch {
			// It just closed, which we hear about separately
		}
	}

	close(code, reason = "") {
		try {
			this.ws.close(code, reason);
		} catch {
			// Already closed
		}
	}
}

/** A WebSocket can only be told why after it's accepted. */
function refuseAtTheDoor() {
	const { 0: client, 1: server } = new WebSocketPair();
	server.accept();
	refuse(server, Reasons.ROOM_NOT_FOUND);
	return new Response(null, { status: 101, webSocket: client });
}
