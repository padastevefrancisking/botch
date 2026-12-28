import { webcrypto } from "node:crypto";

// Cloudflare and newer Node versions have this built in
globalThis.crypto ??= webcrypto;
