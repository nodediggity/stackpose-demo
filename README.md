# stackpose demo

A working example of [stackpose](https://stackpose.com): a backend for frontends built from one YAML file, deployed to Cloudflare, and an iOS app that calls it. Each route is one screen of the app and shows one feature, end to end.

- **The backend:** [`backend/stackpose.yaml`](backend/stackpose.yaml), live at `https://demo.stackpose.dev`.
- **Its upstream:** [`upstream/`](upstream), fake shop APIs at `https://upstream.stackpose.dev`, which can be made slow or failing per request.
- **Sign-in:** an Auth0 tenant, `stackpose-demo.eu.auth0.com`, with one demo user.
- **The iOS app:** [`ios/`](ios), a SwiftUI app shaped like a small outdoor shop's, with a screen for each feature.

## The iOS app

Each screen sends one request to `demo.stackpose.dev` and draws the answer the way a shop's app would. Below it, **Under the hood** shows what stackpose did: the status and round trip, each step's time from `Server-Timing`, the headers stackpose added, and the body.

| | | |
|:-:|:-:|:-:|
| ![The home screen: a welcome, the signed-in demo user, and the demos by feature](docs/screenshots/home.png) | ![One call, three upstreams: Ada Lovelace's orders and picks, from three upstream calls](docs/screenshots/composition.png) | ![Under the hood: each step's time as a bar, user and orders side by side and recommendations after them](docs/screenshots/under-the-hood.png) |
| **Home:** every demo, by feature | **One call, three upstreams** | **Under the hood:** user and orders run side by side |
| ![When upstreams fail: the product with stock unknown, and the failed inventory step](docs/screenshots/failures.png) | ![Stale while it refreshes: the catalogue served stale from the cache](docs/screenshots/caching.png) | ![Your token's claims: the token's sub and scopes](docs/screenshots/tokens.png) |
| **When upstreams fail:** a partial answer | **Stale while it refreshes** | **Your token's claims** |

To run it, open `ios/StackposeDemo.xcodeproj` in Xcode 26 or later and run it on an iPhone simulator. No Apple developer account is needed.

**Signing in.** Sign-up is off. Everyone signs in as the one demo user, whose details are published on purpose and shown in the app:

- **Email:** `demo@stackpose.dev`
- **Password:** `stackpose-demo-2026`

A token from it is for the demo API only, can read only made-up data, and expires in an hour. Each day at 04:00 UTC, [a job](.github/workflows/reset.yml) puts the account back: the password, any lockouts cleared, its refresh tokens revoked, and any other user deleted.

**The client is written by hand,** in the [`DemoKit`](ios/DemoKit) package, not generated from `backend/openapi.json`: stackpose can't know an upstream's types, so the document leaves each field untyped, and a generated client would be too.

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

Pushes to `main` deploy each folder that changed, using the repository secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`. A pull request that changes the backend gets a preview Worker. The backend's check fails if `backend/openapi.json` doesn't match the config.

The iOS check tests `DemoKit`, builds the app and its UI tests, and checks the Xcode project matches `ios/project.yml`. The daily reset uses `AUTH0_RESET_CLIENT_ID` and `AUTH0_RESET_CLIENT_SECRET`, from an Auth0 client that can only manage users and their refresh tokens, and only runs from `main`.

## Licence

MIT. See [LICENSE](LICENSE).
