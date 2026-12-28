import { CODE_LENGTH, CODE_LETTERS } from "./config.js";

/** A random room code (NET-02). */
export function makeCode() {
	let code = "";
	while (code.length < CODE_LENGTH) {
		const [byte] = crypto.getRandomValues(new Uint8Array(1));
		// Skip the uneven rest of the range, so every letter is equally likely
		if (byte < 256 - (256 % CODE_LETTERS.length)) {
			code += CODE_LETTERS[byte % CODE_LETTERS.length];
		}
	}
	return code;
}

/** What someone typed, as a code. Returns "" if it can't be one. */
export function readCode(typed) {
	const code = typed.replace(/[\s-]/g, "").toUpperCase();
	const isCode = code.length === CODE_LENGTH && [...code].every((c) => CODE_LETTERS.includes(c));
	return isCode ? code : "";
}

/**
 * Tries new codes until `open(code)` accepts one. It returns null when the code is already in use.
 */
export async function openWithFreeCode(open, make = makeCode) {
	for (let i = 0; i < 10; i++) {
		const opened = await open(make());
		if (opened !== null) {
			return opened;
		}
	}
	throw new Error("No free code found");
}
