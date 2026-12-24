/**
 * The room service on this computer, without Cloudflare: `node test/local_server.js [port]`.
 * Runs the same rooms as the real one, only the WebSockets are handled here. For tests and trying
 * things out, never for the internet. Prints the port once it's ready.
 */
import "./setup.js";
import { createHash } from "node:crypto";
import { createServer } from "node:http";
import { openWithFreeCode, readCode } from "../src/codes.js";
import { Reasons } from "../src/config.js";
import { Keeper, refuse } from "../src/keeper.js";

const ICE_SERVERS = [];
const rooms = new Map();

class Socket {
	constructor(stream) {
		this.stream = stream;
		this.connection = null;
		this.lastHeard = Date.now();
		this.buffer = Buffer.alloc(0);
	}

	send(text) {
		this.#frame(1, Buffer.from(text));
	}

	close(code, reason = "") {
		this.#frame(8, Buffer.from([code >> 8, code & 255, ...Buffer.from(reason)]));
		this.stream.end();
	}

	/** Returns the texts in it. Null means they closed. */
	read(chunk) {
		this.buffer = Buffer.concat([this.buffer, chunk]);
		const texts = [];
		for (;;) {
			const b = this.buffer;
			if (b.length < 2) return texts;
			let length = b[1] & 127;
			let at = 2;
			if (length === 126) {
				if (b.length < 4) return texts;
				length = b.readUInt16BE(2);
				at = 4;
			} else if (length === 127) {
				throw new Error("Message too big");
			}
			if (b.length < at + 4 + length) return texts;

			const mask = b.subarray(at, at + 4);
			const data = b.subarray(at + 4, at + 4 + length).map((byte, i) => byte ^ mask[i % 4]);
			this.buffer = b.subarray(at + 4 + length);
			const kind = b[0] & 15;
			if (kind === 8) return [...texts, null];
			if (kind === 9) this.#frame(10, Buffer.from(data));
			if (kind === 1) texts.push(Buffer.from(data).toString());
		}
	}

	#frame(kind, data) {
		if (!this.stream.writable) return;
		const head = data.length < 126 ? [data.length] : [126, data.length >> 8, data.length & 255];
		this.stream.write(Buffer.concat([Buffer.from([128 | kind, ...head]), data]));
	}
}

function makeRoom(code) {
	const room = { sockets: new Set(), timer: null };
	room.keeper = new Keeper({
		sockets: () => [...room.sockets],
		iceServers: async () => ICE_SERVERS,
		save: async (state, nextTick) => {
			clearTimeout(room.timer);
			if (state === null) rooms.delete(code);
			else if (nextTick !== null) {
				room.timer = setTimeout(() => room.keeper.tick(Date.now()), nextTick - Date.now());
			}
		},
	});
	return room;
}

async function findRoom(url) {
	if (url === "/host") {
		return openWithFreeCode(async (code) => {
			if (rooms.has(code)) return null;
			const room = makeRoom(code);
			rooms.set(code, room);
			await room.keeper.open(code, Date.now());
			return room;
		});
	}
	return rooms.get(readCode(decodeURIComponent(url.replace("/join/", ""))));
}

const server = createServer((_request, response) => response.end("botch room service"));
server.on("upgrade", async (request, stream) => {
	const accept = createHash("sha1")
		.update(`${request.headers["sec-websocket-key"]}258EAFA5-E914-47DA-95CA-C5AB0DC85B11`)
		.digest("base64");
	stream.write(
		"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" +
			`Sec-WebSocket-Accept: ${accept}\r\n\r\n`,
	);

	const socket = new Socket(stream);
	const chunks = [];
	const keep = (chunk) => chunks.push(chunk);
	stream.on("data", keep);
	stream.on("error", () => stream.destroy());

	const room = await findRoom(request.url);
	if (!room) {
		refuse(socket, Reasons.ROOM_NOT_FOUND);
		return;
	}

	room.sockets.add(socket);
	const receive = (chunk) => {
		for (const text of socket.read(chunk)) {
			socket.lastHeard = Date.now();
			if (text === null) stream.end();
			else if (text === "ping") socket.send("pong");
			else room.keeper.receive(socket, text, Date.now());
		}
	};
	stream.off("data", keep);
	stream.on("data", receive);
	chunks.forEach(receive);
	stream.on("close", () => {
		room.sockets.delete(socket);
		room.keeper.closed(socket, Date.now());
	});
});
server.listen(Number(process.argv[2] ?? 8787), "127.0.0.1", () => {
	console.log(server.address().port);
});
