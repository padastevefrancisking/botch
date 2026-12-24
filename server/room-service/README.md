# Room service

Turns a room code into a room, remembers who joined first, and introduces each game to the host so
they can connect directly. It never receives names, roles or anything about the game.

| File | What it does |
| --- | --- |
| `src/room.js` | Who is in a room, and who hosts it |
| `src/keeper.js` | Reads what games send and answers them |
| `src/codes.js` | Makes and reads room codes |
| `src/config.js` | Limits and waiting times |
| `src/worker.js` | Connects the rest to Cloudflare. The only file that knows Cloudflare |
| `test/local_server.js` | The same service on your own computer |

## On your own computer

Needs only Node 18 or newer. To let the game use it, set `SERVICE_URL` in `constants/net_config.gd` to
`ws://127.0.0.1:8787`, and change it back before you commit.

```bash
node test/local_server.js
```

Run its tests from this folder with `npm test`.

## Putting it online

You do this once. It needs **Node 22.19 or newer** (check with `node --version`). Run everything from
this folder.

1. Make a free account at [dash.cloudflare.com](https://dash.cloudflare.com).
2. Install Cloudflare's tool and sign in. A browser window opens.

   ```bash
   npm ci
   npx wrangler login
   ```

3. Put the service online. The first time, it asks you to choose a `workers.dev` name.

   ```bash
   npm run deploy
   ```

4. It prints an address like `https://botch-rooms.your-name.workers.dev`. Put it in `SERVICE_URL` in
   `constants/net_config.gd`, starting with `wss://` instead of `https://`.

People can now play online, except where a router blocks direct connections. For those, add the relay:

5. In the Cloudflare dashboard, open **Realtime**, then **TURN**, and create a key. The secret is
   shown only once.
6. Give both parts to the service. Each command asks for the value. Never put them in a file here.

   ```bash
   npx wrangler secret put TURN_KEY_ID
   npx wrangler secret put TURN_KEY_SECRET
   ```

Repeat step 3 whenever the code in `src/` changes. Rooms that are open survive it.

## Costs

The free plan is enough for the service itself. The relay has 1,000 GB free and costs $0.05 per GB
after that. Most players connect directly and don't use it. Anyone who opens a room gets a pass for
the relay that lasts 6 hours, so look at its usage in the dashboard now and then.
