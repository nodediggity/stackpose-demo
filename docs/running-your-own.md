# Running your own copy

## Locally

The backend and the upstream are separate projects, each needing Node 22.19 or later. Start the upstream first:

```sh
cd upstream
npm install
npm test
npm run dev
```

Then the backend, in another terminal:

```sh
cd backend
npm install
npm run validate
npm run dev
```

Locally, the backend still calls the deployed upstream at `https://upstream.stackpose.dev`, because that's its `baseUrl` in `stackpose.yaml`. To call your local upstream instead, change the three upstreams' `baseUrl` to the address `wrangler dev` prints.

`/demo/partner` fails its step with `missing_value` locally, unless the partner client's ID and secret are in `backend/.dev.vars` as `PARTNER_CLIENT_ID` and `PARTNER_CLIENT_SECRET`. Wrangler reads that file, and `.gitignore` keeps it out of git.

## Deploying to your own account

You need a Cloudflare zone and an Auth0 tenant. Change these:

| What | Where |
|---|---|
| Hostnames | `routes` in [`backend/wrangler.toml`](../backend/wrangler.toml) and [`upstream/wrangler.toml`](../upstream/wrangler.toml), and the upstreams' `baseUrl` in [`backend/stackpose.yaml`](../backend/stackpose.yaml) |
| Auth0 tenant | `tokens`, and the partner upstream's `tokenUrl` and `audience`, in `backend/stackpose.yaml`; `AUTH0_ISSUER` in `upstream/wrangler.toml` |
| KV namespace | Create one with `npx wrangler kv namespace create`, and put its id in `backend/wrangler.toml` |
| Partner credentials | `npx wrangler secret put PARTNER_CLIENT_ID` and `PARTNER_CLIENT_SECRET` in `backend/`, from a machine-to-machine client granted your upstream API |
| The app | Your tenant's domain and native client ID in [`ios/App/Auth0.plist`](../ios/App/Auth0.plist), and the base URL in [`ios/App/Composition.swift`](../ios/App/Composition.swift) |

Then deploy each project with `npm run deploy`, the upstream first. To deploy from GitHub instead, see [CI and deploying](ci.md).

The backend and the upstream are Workers on the same zone, so `backend/wrangler.toml` sets the `global_fetch_strictly_public` compatibility flag. Without it, Cloudflare answers the backend's calls to the upstream with 404. See [stackpose's deploying guide](https://github.com/nodediggity/stackpose/blob/main/docs/deploying.md).

`demo.stackpose.dev` also has a Cloudflare rate limiting rule, set on the zone in the dashboard rather than in this repository: 10 requests every 10 seconds from one IP address.
