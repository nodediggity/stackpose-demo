# stackpose demo

A working example of [stackpose](https://stackpose.com): a backend for frontends built from one YAML file, deployed to Cloudflare, and an iOS app that calls it. Each route is one screen of the app and shows one feature, end to end.

- **The backend:** [`backend/stackpose.yaml`](backend/stackpose.yaml), live at `https://demo.stackpose.dev`.
- **Its upstream:** [`upstream/`](upstream), fake shop APIs at `https://upstream.stackpose.dev`, which can be made slow or failing per request.
- **Sign-in:** an Auth0 tenant, `stackpose-demo.eu.auth0.com`.
- **The iOS app:** coming in [`ios/`](ios).

## Try it

```sh
curl https://demo.stackpose.dev/demo/overview/1
curl -i "https://demo.stackpose.dev/demo/products/2?reviews=fail&inventory=fail"
curl -i https://demo.stackpose.dev/demo/catalog
curl -H "x-app-version: 2.0.0" https://demo.stackpose.dev/demo/profile
```

## What each route shows

| Route | Feature | Try |
|---|---|---|
| `/demo/overview/:userId` | One call for three upstream calls, two in parallel, shaped to what the screen shows | Compare it with `https://upstream.stackpose.dev/users/1`. `Server-Timing` shows the waterfall. |
| `/demo/products/:id` | `onError: omit`, `default` and `partial`, timeouts and retries | `?reviews=`, `?recommendations=` and `?inventory=`, each `ok`, `slow`, `fail` or `flaky`. With `flaky`, add a new `&key=` each time to see the retry work. |
| `/demo/catalog` | Caching with stale answers, in the Cache API | Call it twice: `x-stackpose-cache` goes from `miss` to `hit`. After a minute it's `stale`, and the next call has a new `madeAt`. |
| `/demo/catalog/global` | The same, kept in KV for every data centre | |
| `/demo/profile` | App versions sharing steps with `extends` | `x-app-version: 1.4.0`, then `2.0.0`. |
| `/demo/feed` | `token: optional` | Signed out, then with a token: `forYou` fills in. |
| `/demo/me` | A required token, and its claims in a step's path, cached per user | Without a token: 401. |
| `/demo/account/orders` | `auth: forward`: the upstream checks the user's own token | |
| `/demo/partner` | `oauth2-client-credentials`: the upstream trusts only stackpose's own token | Call `https://upstream.stackpose.dev/partner/catalog` yourself: 401. |

## Running it yourself

Each folder is its own project, with Node 22.19 or later:

```sh
cd upstream && npm install && npm test && npm run dev
cd backend && npm install && npx stackpose validate && npm run dev
```

To deploy your own copy, you'll need your own Cloudflare zone and Auth0 tenant:

- **Hostnames:** change `routes` in both `wrangler.toml` files.
- **Auth0:** change `tokens` and the partner upstream's `tokenUrl` in `backend/stackpose.yaml`, and `AUTH0_ISSUER` in `upstream/wrangler.toml`.
- **KV:** create a namespace with `npx wrangler kv namespace create`, and put its id in `backend/wrangler.toml`.
- **Secrets:** set `PARTNER_CLIENT_ID` and `PARTNER_CLIENT_SECRET` with `npx wrangler secret put`, from a machine-to-machine client granted your upstream API.

The backend and the upstream are on the same zone, so `backend/wrangler.toml` sets `global_fetch_strictly_public`. Without it, Cloudflare answers the backend's calls to the upstream with 404.

## Deploying

Pushes to `main` deploy each folder that changed, using the repository secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`. A pull request that changes the backend gets a preview Worker. The backend's check fails if `backend/openapi.json` doesn't match the config, because the iOS app's client is generated from it.

## Licence

MIT. See [LICENSE](LICENSE).
